import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/almanac.dart';
import '../core/calendar/bahire_hasab.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../screens/today_screen.dart';
import '../ui/common.dart';

class YearStepper extends StatelessWidget {
  const YearStepper({super.key, required this.year, required this.onChanged, this.subtitle});
  final int year;
  final ValueChanged<int> onChanged;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    final t = context.tone, app = context.app;
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      IconButton(tooltip: '${year - 1}', onPressed: year > 1800 ? () => onChanged(year - 1) : null, icon: Icon(Icons.chevron_left_rounded, size: 32, color: t.text)),
      Expanded(child: Column(children: [
        Text(app.num(year), style: sans(40, w: 850, width: 112, color: t.text, height: 1.2)),
        if (subtitle != null) Text(subtitle!, textAlign: TextAlign.center, style: sans(14.5, color: t.sub)),
      ])),
      IconButton(tooltip: '${year + 1}', onPressed: year < 2199 ? () => onChanged(year + 1) : null, icon: Icon(Icons.chevron_right_rounded, size: 32, color: t.text)),
    ]);
  }
}

class HolidaysScreen extends StatefulWidget {
  const HolidaysScreen({super.key, required this.onOpenDay});
  final ValueChanged<EthDate> onOpenDay;
  @override
  State<HolidaysScreen> createState() => _HolidaysScreenState();
}

class _HolidaysScreenState extends State<HolidaysScreen> {
  late int year = context.appRead.today.year;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, list = app.almanac.holidaysOf(year);
    final g = EthDate(year, 1, 1).gregorian.year;
    int? month;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('holidays'))),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: YearStepper(year: year, onChanged: (y) => setState(() => year = y), subtitle: '$g/${(g + 1) % 100}  ·  ${app.t('daysOff', {'n': list.where((h) => h.def.isPublic).length})}')),
        for (final h in list) ...[
          if (h.date.month != month) Padding(
            padding: const EdgeInsets.fromLTRB(gutter, 20, gutter, 4),
            child: Text(app.month(month = h.date.month), style: serif(18, color: t.monthInk(h.date.month)))),
          HolidayRow(h, showRelative: h.jdn >= app.today.jdn && h.jdn - app.today.jdn < 100, onTap: () {
            Navigator.pop(context);
            widget.onOpenDay(h.date);
          }),
        ],
      ]),
    );
  }
}

/// The computus worked through, step by step, for any year.
class BahireHasabScreen extends StatefulWidget {
  const BahireHasabScreen({super.key});
  @override
  State<BahireHasabScreen> createState() => _BahireHasabScreenState();
}

class _BahireHasabScreenState extends State<BahireHasabScreen> {
  late int year = context.appRead.today.year;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, b = BahireHasab(year), n = app.num;
    final md = b.metqiDate;
    // Shows a remainder as the whole cycles taken away.
    String rest(int v, int cycle) => v < cycle ? '$v' : '$v − $cycle × ${v ~/ cycle}';
    final steps = <(String, String, String)>[
      ('ameteAlem', '5500 + $year', n(b.ameteAlem)),
      ('medeb', rest(b.ameteAlem, 19), n(b.medeb)),
      ('wenber', b.medeb == 0 ? '19 − 1' : '${b.medeb} − 1', n(b.wenber)),
      ('abektie', '${b.wenber} × 11 = ${rest(b.wenber * 11, 30)}', n(b.abektie)),
      ('metqi', b.wenber == 0 ? '30' : '${b.wenber} × 19 = ${rest(b.wenber * 19, 30)}', n(b.metqi)),
      ('tewsak', '${app.short(md)}, ${app.weekday(md)}', n(b.tewsak)),
      ('mebaja', '${b.metqi} + ${b.tewsak}${b.metqi + b.tewsak > 30 ? ' − 30' : ''}', n(b.mebajaHamer)),
    ];
    final defs = {for (final h in CalendarData.instance.holidays) h.id: h.name};
    final feasts = <(String, EthDate)>[
      ('nineveh', b.nineveh), ('abiytsom', b.abiyTsom), ('debrezeit', b.debreZeit), ('hosanna', b.hosanna), ('siklet', b.siklet), ('fasika', b.fasika),
      ('rikbe', b.rikbeKahnat), ('erget', b.erget), ('peraklitos', b.peraklitos), ('hawaryat', b.tsomeHawaryat),
    ];
    final genna = EthDate(year, 4, gennaDay(year));
    return Scaffold(
      appBar: AppBar(title: Text(app.t('bahire'))),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: YearStepper(year: year, onChanged: (y) => setState(() => year = y), subtitle: CalendarData.instance.evangelists[app.lang]![b.evangelist])),
        const SizedBox(height: 12),
        for (final (key, how, value) in steps)
          Padding(padding: const EdgeInsets.symmetric(horizontal: gutter, vertical: 9), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.t(key), style: serif(18, color: t.text)),
              Text(how, style: sans(14, color: t.sub, height: 1.4)),
            ])),
            Text(value, style: sans(28, w: 800, width: 108, color: context.accent)),
          ])),
        SectionTitle(app.t('movable')),
        for (final (id, d) in [('genna', genna), ...feasts])
          RowTile(
            leading: DayBadge(text: n(d.day), color: id == 'fasika' ? t.monthFill(d.month) : t.line),
            title: defs[id]!.of(app.lang),
            subtitle: '${app.weekday(d)}, ${app.month(d.month)}  ·  ${app.greg(d)}'),
      ]),
    );
  }
}
