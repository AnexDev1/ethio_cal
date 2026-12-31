import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/almanac.dart';
import '../core/calendar/eth_date.dart';
import '../ui/common.dart';
import '../ui/paint.dart';
import 'day_details.dart';
import 'share_day.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.onOpenDay});
  final void Function(EthDate) onOpenDay;
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  Timer? _timer;
  bool _ethiopian = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick();
  }

  /// Wakes at the start of each minute, so the clock never lags.
  void _tick() {
    _timer?.cancel();
    final n = DateTime.now();
    _timer = Timer(Duration(milliseconds: 60000 - n.second * 1000 - n.millisecond + 20), () {
      if (mounted) setState(_tick);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) setState(_tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, now = app.now, today = app.today;
    final jdn = today.jdn;
    final soon = <(int, Widget)>[
      for (final h in app.almanac.upcoming(today.addDays(1), count: 4)) (h.jdn, HolidayRow(h, onTap: () => widget.onOpenDay(h.date))),
      for (final e in app.events)
        if (e.nextOn(jdn + 1) case final int j when e.repeat != 'daily' && j - jdn < 60) (j, EventRow(e, jdn: j, showDate: true)),
    ]..sort((a, b) => a.$1 - b.$1);
    final fill = t.monthFill(today.month);
    final wide = context.wide;
    final current = [
        _Hero(today),
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 24, gutter, 22),
          child: _Clock(now.hour * 60 + now.minute),
        ),
        DayDetails(today),
    ];
    final next = [
        SectionTitle(app.t('comingUp'), top: 18),
        for (final s in soon.take(5)) s.$2,
        SectionTitle(
          app.t('timePassed'),
          trailing: Segments<bool>(
            values: const [true, false],
            selected: _ethiopian,
            label: (v) => app.t(v ? 'ethiopian' : 'gregorian'),
            onChanged: (v) => setState(() => _ethiopian = v),
          ),
        ),
        _Progress(today, now, ethiopian: _ethiopian),
        const SizedBox(height: 24),
        TibebBand(month: today.month, height: 18),
    ];
    const pad = EdgeInsets.only(bottom: 96);
    final list = wide
        ? Row(children: [
            Expanded(child: ListView(padding: pad, children: current)),
            Expanded(child: SafeArea(bottom: false, left: false, child: ListView(padding: pad, children: next))),
          ])
        : ListView(padding: pad, children: [...current, ...next]);
    return Stack(children: [
      list,
      // Keeps the month's colour behind the status bar once the header is gone.
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: onColor(fill) == Colors.white ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: FractionallySizedBox(widthFactor: wide ? 0.5 : 1, child: Container(height: MediaQuery.paddingOf(context).top, color: fill)),
      ),
    ]);
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.d);
  final EthDate d;
  @override
  Widget build(BuildContext context) {
    final app = context.app, fill = context.tone.monthFill(d.month), on = onColor(fill);
    final soft = Color.lerp(fill, on, 0.86)!;
    final hijri = app.layers.contains('islamic') ? app.hijri(d) : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: on == Colors.white ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: fill,
        child: Column(children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 8),
          Padding(
            padding: const EdgeInsets.only(left: gutter, right: 8),
            child: Row(children: [
              Expanded(child: Text(app.weekday(d), style: serif(26, color: on))),
              IconButton(
                tooltip: app.t('shareDay'),
                icon: Icon(Icons.ios_share_rounded, color: on),
                onPressed: () => shareDay(context, d),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 18),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Flexible(
                flex: 11,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    app.num(d.day),
                    style: app.geez ? serif(150, color: on, height: 1.1) : sans(176, w: 900, width: 112, color: on, height: 1.02).copyWith(letterSpacing: -1),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                flex: 10,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(fit: BoxFit.scaleDown, child: Text(app.month(d.month), style: serif(34, color: on, height: 1.25))),
                  Text('${app.num(d.year)} ${app.t('ec')}', style: sans(20, w: 650, color: on, height: 1.35)),
                  const SizedBox(height: 10),
                  Text(app.greg(d), style: sans(15, w: 550, color: soft, height: 1.35)),
                  if (hijri != null) Text(hijri, style: sans(13.5, w: 500, color: soft, height: 1.45)),
                ]),
              ),
            ]),
          ),
          TibebBand(month: d.month, height: 27, on: fill),
          const SizedBox(height: 10),
        ]),
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock(this.minutes);
  final int minutes;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, e = EthTime.fromMinutes(minutes);
    final western = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));
    return MergeSemantics(
      child: Row(children: [
        DayRing(minutes: minutes, size: 124),
        const SizedBox(width: 22),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(e.label, style: sans(60, w: 750, width: 108, color: t.text, height: 1.05).copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
          Text(app.period(e.period), style: serif(20, color: context.accent, height: 1.4)),
          Text('$western${app.zone == 'addis' ? '  ·  ${app.t('addis')}' : ''}', style: sans(14.5, color: t.sub, height: 1.5)),
        ])),
      ]),
    );
  }
}

class HolidayRow extends StatelessWidget {
  const HolidayRow(this.h, {super.key, this.onTap, this.showRelative = true});
  final Holiday h;
  final VoidCallback? onTap;
  final bool showRelative;
  @override
  Widget build(BuildContext context) {
    final app = context.app, d = h.date, t = context.tone;
    final left = h.jdn - app.today.jdn;
    return RowTile(
      onTap: onTap,
      leading: DayBadge(text: app.num(d.day), color: h.def.isPublic ? t.monthFill(d.month) : t.line),
      title: h.def.name.of(app.lang),
      subtitle: '${app.weekday(d)}, ${app.month(d.month)}  ·  ${app.gregShort(d)}',
      trailing: showRelative ? Text(app.relative(left), style: sans(13.5, w: 600, color: t.sub)) : null,
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.d, this.now, {required this.ethiopian});
  final EthDate d;
  final DateTime now;
  final bool ethiopian;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    final s = (now.hour * 60 + now.minute) / 1440;
    final g = DateTime.utc(now.year, now.month, now.day);
    final doy = g.difference(DateTime.utc(g.year)).inDays;
    final rows = ethiopian
        ? [
            (app.weekday(d), s),
            ('${app.t('week')} ${app.num((d.dayOfYear - 1) ~/ 7 + 1)}', (d.weekday - 1 + s) / 7),
            (app.month(d.month), (d.day - 1 + s) / EthDate.daysInMonth(d.year, d.month)),
            (app.num(d.year), (d.dayOfYear - 1 + s) / EthDate.daysInYear(d.year)),
          ]
        : [
            (app.weekday(d), s),
            ('${app.t('week')} ${doy ~/ 7 + 1}', (d.weekday - 1 + s) / 7),
            (app.gregMonth(g.month), (g.day - 1 + s) / DateTime.utc(g.year, g.month + 1, 0).day),
            ('${g.year}', (doy + s) / DateTime.utc(g.year + 1).difference(DateTime.utc(g.year)).inDays),
          ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: gutter),
      child: Column(children: [
        for (final (label, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              SizedBox(width: 92, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(14, w: 600, color: t.text))),
              const SizedBox(width: 10),
              Expanded(child: DotMeter(value: v)),
              SizedBox(width: 48, child: Text('${(v * 100).floor()}%', textAlign: TextAlign.end, style: sans(14, w: 650, color: t.text))),
            ]),
          ),
      ]),
    );
  }
}
