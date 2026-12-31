import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/calendar/almanac.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../core/calendar/hijri.dart';
import 'native.dart';
import 'strings.dart';

class CalEvent {
  final String id, title;
  final EthDate date;

  /// Minutes past midnight, or null for all day.
  final int? time;

  /// none, daily, weekly, monthly or yearly, all counted in Ethiopian dates.
  final String repeat;

  /// Minutes before the event, or null for no reminder.
  final int? remind;
  final int color;
  final bool pinned;
  const CalEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.repeat = 'none',
    this.remind,
    this.color = 0xFF1F8565,
    this.pinned = false,
  });

  CalEvent.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      title = j['title'],
      date = EthDate(j['y'], j['m'], j['d']),
      time = j['time'],
      repeat = j['repeat'] ?? 'none',
      remind = j['remind'],
      color = j['color'] ?? 0xFF1F8565,
      pinned = j['pinned'] ?? false;

  Map<String, Object?> toJson() => {
    'id': id, 'title': title, 'y': date.year, 'm': date.month, 'd': date.day,
    'time': time, 'repeat': repeat, 'remind': remind, 'color': color, 'pinned': pinned,
  };

  CalEvent unpinned() => CalEvent(
    id: id, title: title, date: date, time: time, repeat: repeat, remind: remind, color: color);

  /// First occurrence on or after [from], or null when the event is over.
  /// Mirrors Event.nextOn in Store.kt.
  int? nextOn(int from) {
    final start = date.jdn;
    if (start >= from) return start;
    switch (repeat) {
      case 'daily':
        return from;
      case 'weekly':
        return from + (start - from) % 7;
      case 'monthly':
        var d = EthDate.fromJdn(from);
        for (var i = 0; i < 3; i++) {
          // Pagume is short, so later days of the month skip it.
          if (date.day <= EthDate.daysInMonth(d.year, d.month)) {
            final j = EthDate(d.year, d.month, date.day).jdn;
            if (j >= from) return j;
          }
          d = EthDate(d.year, d.month, 1).addMonths(1);
        }
        return null;
      case 'yearly':
        final y = EthDate.fromJdn(from).year;
        for (final yy in [y, y + 1]) {
          final max = EthDate.daysInMonth(yy, date.month);
          final j = EthDate(yy, date.month, date.day > max ? max : date.day).jdn;
          if (j >= from) return j;
        }
        return null;
    }
    return null;
  }

  bool occursOn(int jdn) => nextOn(jdn) == jdn;
}

class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    final saved = _prefs.getString(_key);
    if (saved != null) {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      lang = j['lang'] ?? lang;
      themeMode = ThemeMode.values.byName(j['theme'] ?? 'system');
      geez = j['geez'] ?? geez;
      weekStart = j['weekStart'] ?? weekStart;
      layers = {...?(j['layers'] as List?)?.cast<String>()};
      hijriAdjust = j['hijriAdjust'] ?? hijriAdjust;
      zone = j['zone'] ?? zone;
      statusDate = j['statusDate'] ?? statusDate;
      dynamicIcon = j['dynamicIcon'] ?? dynamicIcon;
      onboarded = j['onboarded'] ?? onboarded;
      _events = [for (final e in j['events'] as List? ?? const []) CalEvent.fromJson(e)];
    } else if (_prefs.getBool('isDarkMode') case final bool dark) {
      // Carries over the theme picked in version 1.
      themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    }
    _rebuildAlmanac();
  }

  static const _key = 'state_v2';
  static Future<AppState> load() async => AppState(await SharedPreferences.getInstance());
  final SharedPreferences _prefs;

  String lang = 'am';
  ThemeMode themeMode = ThemeMode.system;
  bool geez = false;
  int weekStart = 7;
  Set<String> layers = {'national', 'orthodox', 'islamic', 'cultural'};
  int hijriAdjust = 0;
  String zone = 'device';
  bool statusDate = false;

  /// The app icon shows sunrise, midday or evening.
  bool dynamicIcon = true;
  bool onboarded = false;
  List<CalEvent> _events = [];
  late Almanac almanac;

  List<CalEvent> get events => List.unmodifiable(_events);

  void _rebuildAlmanac() => almanac = Almanac(layers: layers, hijriAdjust: hijriAdjust);

  Map<String, Object?> _toJson() => {
    'lang': lang, 'theme': themeMode.name, 'geez': geez, 'weekStart': weekStart,
    'layers': layers.toList(), 'hijriAdjust': hijriAdjust, 'zone': zone,
    'statusDate': statusDate, 'dynamicIcon': dynamicIcon, 'onboarded': onboarded,
    'events': [for (final e in _events) e.toJson()],
  };

  Timer? _syncTimer;

  /// Applies a change, saves it and passes it on to the widgets.
  void update(void Function(AppState s) change) {
    change(this);
    _rebuildAlmanac();
    notifyListeners();
    _prefs.setString(_key, jsonEncode(_toJson()));
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(milliseconds: 250), syncNow);
  }

  Future<void> syncNow() => Native.sync(_toJson());

  /// Finishes a pending sync, so Android draws with the current settings.
  Future<void> flush() async {
    if (_syncTimer?.isActive ?? false) {
      _syncTimer!.cancel();
      await syncNow();
    }
  }

  void saveEvent(CalEvent e) => update((s) {
    final i = s._events.indexWhere((x) => x.id == e.id);
    // Only one event can own the countdown widget.
    if (e.pinned) s._events = [for (final x in s._events) x.unpinned()];
    i < 0 ? s._events.add(e) : s._events[i] = e;
  });

  void deleteEvent(String id) => update((s) => s._events.removeWhere((e) => e.id == id));

  // ---- "now", in the zone the person chose ----

  /// Wall-clock fields for the chosen zone. Addis Ababa is always UTC+3.
  DateTime get now => zone == 'addis'
      ? DateTime.now().toUtc().add(const Duration(hours: 3))
      : DateTime.now();
  EthDate get today => EthDate.fromDateTime(now);

  // ---- text ----

  CalendarData get _d => CalendarData.instance;
  String t(String key, [Map<String, Object> args = const {}]) => translate(lang, key, args);
  String num(int n) => geez ? toGeez(n) : '$n';
  String month(int m) => _d.months[lang]![m - 1];
  String weekday(EthDate d) => _d.weekdays[lang]![d.weekday - 1];
  String weekdayShort(int iso) => _d.weekdaysShort[lang]![iso - 1];
  String gregMonth(int m) => _d.gregorianMonths[lang]![m - 1];
  String period(int i) => _d.periods[lang]![i];
  String full(EthDate d) => '${month(d.month)} ${num(d.day)}, ${num(d.year)}';
  String short(EthDate d) => '${month(d.month)} ${num(d.day)}';
  String gregShort(EthDate d) => '${gregMonth(d.gregorian.month)} ${d.gregorian.day}';
  String greg(EthDate d) {
    final g = d.gregorian;
    return '${gregMonth(g.month)} ${g.day}, ${g.year}';
  }

  String? hijri(EthDate d) {
    final h = HijriDate.fromJdn(d.jdn, adjust: hijriAdjust);
    return h == null ? null : '${_d.hijriMonths[lang]![h.month - 1]} ${h.day}, ${h.year}';
  }

  String time(int minutes) {
    final e = EthTime.fromMinutes(minutes);
    return '${e.label} ${period(e.period)}';
  }

  /// "Today", "Tomorrow" or "in 12 days".
  String relative(int days) => switch (days) {
    0 => t('today'),
    1 => t('tomorrow'),
    > 1 => t('inDays', {'n': num(days)}),
    _ => t('daysAgo', {'n': num(-days)}),
  };

  String fastLabel(FastDay f) => _d.fasts[f.id]!.of(lang);
}

extension StateX on BuildContext {
  /// Rebuilds this widget when any setting or event changes.
  AppState get app => watch<AppState>();
  AppState get appRead => read<AppState>();
}
