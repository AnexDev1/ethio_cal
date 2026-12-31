import 'dart:convert';

import 'package:flutter/services.dart';

typedef Names = Map<String, List<String>>;

/// Names, holidays and tables from assets/data/calendar.json. The Android
/// widgets read the same file, so the app and the widgets always agree.
class CalendarData {
  CalendarData._(Map<String, dynamic> j)
    : months = _names(j['months']),
      gregorianMonths = _names(j['gregorianMonths']),
      hijriMonths = _names(j['hijriMonths']),
      weekdays = _names(j['weekdays']),
      weekdaysShort = _names(j['weekdaysShort']),
      periods = _names(j['periods']),
      evangelists = _names(j['evangelists']),
      monthColors = [
        for (final c in j['monthColors'] as List)
          Color(0xFF000000 | int.parse((c as String).substring(1), radix: 16)),
      ],
      tibeb = [for (final p in j['tibeb'] as List) (p as List).cast<String>()],
      holidays = [
        for (final h in j['holidays'] as List)
          HolidayDef._(h as Map<String, dynamic>),
      ],
      saints = [for (final s in j['saints'] as List) L10nText._(s)],
      fasts = {
        for (final e in (j['fasts'] as Map<String, dynamic>).entries)
          e.key: L10nText._(e.value),
      },
      hijriFirstYear = j['hijriTable']['firstYear'],
      hijriStartJdn = j['hijriTable']['startJdn'],
      hijriMasks = (j['hijriTable']['masks'] as List).cast<int>();

  static late CalendarData instance;
  static Future<void> load() async =>
      parse(await rootBundle.loadString('assets/data/calendar.json'));
  static void parse(String source) =>
      instance = CalendarData._(jsonDecode(source) as Map<String, dynamic>);

  static Names _names(dynamic v) => {
    for (final e in (v as Map<String, dynamic>).entries)
      e.key: (e.value as List).cast<String>(),
  };

  final Names months, gregorianMonths, hijriMonths;
  final Names weekdays, weekdaysShort, periods, evangelists;
  final List<Color> monthColors;
  final List<List<String>> tibeb;
  final List<HolidayDef> holidays;
  final List<L10nText> saints;
  final Map<String, L10nText> fasts;
  final int hijriFirstYear, hijriStartJdn;
  final List<int> hijriMasks;
}

/// Text in several languages. Tigrinya falls back to Amharic, Oromo to English.
class L10nText {
  final Map<String, String> _v;
  L10nText._(dynamic j)
    : _v = {
        for (final e in (j as Map<String, dynamic>).entries)
          if (e.value != null) e.key: e.value as String,
      };
  String of(String lang) => _v[lang] ?? (lang == 'ti' ? _v['am'] : null) ?? _v['en']!;
}

class HolidayDef {
  HolidayDef._(Map<String, dynamic> j)
    : id = j['id'],
      category = j['cat'],
      isPublic = j['public'],
      rule = j['rule'],
      month = j['m'] ?? 0,
      day = j['d'] ?? 0,
      offset = j['offset'] ?? 0,
      name = L10nText._(j['name']),
      greeting = j['greet'] == null ? null : L10nText._(j['greet']),
      about = j['about'] == null ? null : L10nText._(j['about']);

  final String id, category, rule;
  final bool isPublic;
  final int month, day, offset;
  final L10nText name;
  final L10nText? greeting, about;

  /// Set by moon sighting, so the announced day can move by one.
  bool get isApproximate => rule == 'hijri';
}
