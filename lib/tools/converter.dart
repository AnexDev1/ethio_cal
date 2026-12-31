import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../core/calendar/hijri.dart';
import '../screens/day_details.dart';
import '../ui/common.dart';

/// One day in three calendars. Change any of them and the others follow.
class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});
  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  late EthDate d = context.appRead.today;

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, g = d.gregorian, h = HijriDate.fromJdn(d.jdn, adjust: app.hijriAdjust);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('converter'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(0, 8, 0, 32), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.weekday(d), style: serif(30, color: t.monthInk(d.month), height: 1.3)),
            Text(app.relative(d.jdn - app.today.jdn), style: sans(15, color: t.sub, height: 1.4)),
            const SizedBox(height: 18),
            PickField(label: app.t('ethiopian'), value: app.full(d), detail: toGeez(d.day) + (d.year > 0 ? '  ${app.month(d.month)}  ${toGeez(d.year)}' : ''), onTap: () async {
              final p = await pickEthDate(context, d);
              if (p != null) setState(() => d = p);
            }),
            const SizedBox(height: 12),
            PickField(label: app.t('gregorian'), value: app.greg(d), detail: '${g.year}-${g.month.toString().padLeft(2, '0')}-${g.day.toString().padLeft(2, '0')}', onTap: () async {
              final p = await pickParts(context, years: (1808, 2206), months: app.gregMonth, monthCount: 12, daysIn: (y, m) => DateTime.utc(y, m + 1, 0).day, initial: (g.year, g.month, g.day));
              if (p != null) setState(() => d = EthDate.fromJdn(gregorianToJdn(p.$1, p.$2, p.$3)));
            }),
            const SizedBox(height: 12),
            if (h != null)
              PickField(label: app.t('hijri'), value: app.hijri(d)!, detail: app.t('moonNote'), onTap: () async {
                final names = CalendarData.instance.hijriMonths[app.lang]!;
                final p = await pickParts(context, years: (1400, 1499), months: (m) => names[m - 1], monthCount: 12, daysIn: HijriDate.daysInMonth, initial: (h.year, h.month, h.day));
                if (p != null) setState(() => d = EthDate.fromJdn(HijriDate.toJdn(p.$1, p.$2, p.$3, adjust: app.hijriAdjust)!));
              }),
          ])),
        const SizedBox(height: 26),
        DayDetails(d),
      ]),
    );
  }
}

/// Day, month and year wheels for a calendar with [monthCount] months.
Future<(int, int, int)?> pickParts(BuildContext context, {required (int, int) years, required String Function(int) months, required int monthCount, required int Function(int, int) daysIn, required (int, int, int) initial}) =>
    showModalBottomSheet<(int, int, int)>(context: context, builder: (_) => _Parts(years, months, monthCount, daysIn, initial));

class _Parts extends StatefulWidget {
  const _Parts(this.years, this.months, this.monthCount, this.daysIn, this.initial);
  final (int, int) years;
  final String Function(int) months;
  final int monthCount;
  final int Function(int, int) daysIn;
  final (int, int, int) initial;
  @override
  State<_Parts> createState() => _PartsState();
}

class _PartsState extends State<_Parts> {
  late int y = widget.initial.$1, m = widget.initial.$2, d = widget.initial.$3;
  late final _dc = FixedExtentScrollController(initialItem: d - 1), _mc = FixedExtentScrollController(initialItem: m - 1), _yc = FixedExtentScrollController(initialItem: y - widget.years.$1);
  @override
  void dispose() {
    for (final c in [_dc, _mc, _yc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(VoidCallback f) => setState(() {
    f();
    final max = widget.daysIn(y, m);
    if (d > max) {
      d = max;
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _dc.jumpToItem(d - 1) : null);
    }
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tone, app = context.app;
    Widget wheel(FixedExtentScrollController c, int n, String Function(int) text, ValueChanged<int> on, int flex) => Expanded(flex: flex, child: ListWheelScrollView.useDelegate(
      controller: c, itemExtent: 44, physics: const FixedExtentScrollPhysics(), diameterRatio: 1.4, overAndUnderCenterOpacity: 0.4, onSelectedItemChanged: on,
      childDelegate: ListWheelChildBuilderDelegate(childCount: n, builder: (_, i) => Center(child: Text(text(i), maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(19, w: 600, color: t.text))))));
    return SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 220, child: Row(children: [
        wheel(_dc, widget.daysIn(y, m), (i) => '${i + 1}', (i) => _set(() => d = i + 1), 2),
        wheel(_mc, widget.monthCount, (i) => widget.months(i + 1), (i) => _set(() => m = i + 1), 4),
        wheel(_yc, widget.years.$2 - widget.years.$1 + 1, (i) => '${widget.years.$1 + i}', (i) => _set(() => y = widget.years.$1 + i), 2),
      ])),
      const SizedBox(height: 12),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context, (y, m, d)), child: Text(app.t('done')))),
    ])));
  }
}
