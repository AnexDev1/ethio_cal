import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/almanac.dart';
import '../core/calendar/bahire_hasab.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../ui/common.dart';
import '../ui/paint.dart';
import 'day_details.dart';
import 'event_editor.dart';
import 'today_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.onMonth});

  /// Reports the month in view, which recolours the app around it.
  final ValueChanged<int> onMonth;
  @override
  State<CalendarScreen> createState() => CalendarScreenState();
}

class CalendarScreenState extends State<CalendarScreen> {
  static const _firstYear = 1800;
  static int _page(int y, int m) => (y - _firstYear) * 13 + m - 1;

  late EthDate selected = context.appRead.today;
  late int year = selected.year, month = selected.month;
  late final _pages = PageController(initialPage: _page(year, month));
  bool _yearView = false;
  final _grid = GlobalKey();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void open(EthDate d) {
    final far = (_page(d.year, d.month) - _page(year, month)).abs() > 1;
    setState(() {
      selected = d;
      year = d.year;
      month = d.month;
      _yearView = false;
    });
    widget.onMonth(d.month);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pages.hasClients) return;
      final p = _page(d.year, d.month);
      far || MediaQuery.disableAnimationsOf(context)
          ? _pages.jumpToPage(p)
          : _pages.animateToPage(p, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    });
  }

  void _turned(int page) {
    final y = _firstYear + page ~/ 13, m = page % 13 + 1;
    if (y == year && m == month) return;
    HapticFeedback.selectionClick();
    final today = context.appRead.today;
    setState(() {
      year = y;
      month = m;
      final max = EthDate.daysInMonth(y, m);
      selected = today.year == y && today.month == m ? today : EthDate(y, m, selected.day > max ? max : selected.day);
    });
    widget.onMonth(m);
  }

  static int rowsFor(int y, int m, int weekStart) {
    final offset = (EthDate(y, m, 1).weekday - weekStart) % 7;
    return (offset + EthDate.daysInMonth(y, m) + 6) ~/ 7;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, today = app.today;
    final onToday = selected == today && !_yearView && month == today.month && year == today.year;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 12, 8, 6),
          child: Row(children: [
            Segments<bool>(
              values: const [false, true],
              selected: _yearView,
              label: (v) => app.t(v ? 'year' : 'month'),
              onChanged: (v) => setState(() => _yearView = v),
            ),
            const Spacer(),
            if (!onToday) TextButton(onPressed: () => open(today), child: Text(app.t('today'))),
            IconButton(
              tooltip: app.t('goToDate'),
              icon: Icon(Icons.edit_calendar_rounded, color: t.text),
              onPressed: () async {
                final d = await pickEthDate(context, selected);
                if (d != null) open(d);
              },
            ),
          ]),
        ),
        Expanded(child: _yearView ? _YearView(year: year, onYear: (y) => setState(() => year = y), onMonth: (m) => open(EthDate(year, m, year == today.year && m == today.month ? today.day : 1))) : _month(app, t)),
      ]),
    );
  }

  Widget _month(AppState app, Tone t) {
    final first = EthDate(year, month, 1).gregorian;
    final last = EthDate(year, month, EthDate.daysInMonth(year, month)).gregorian;
    final span = first.month == last.month
        ? '${app.gregMonth(first.month)} ${first.year}'
        : '${app.gregMonth(first.month)}${first.year == last.year ? '' : ' ${first.year}'} – ${app.gregMonth(last.month)} ${last.year}';
    final cell = context.wide ? ((MediaQuery.sizeOf(context).height - 270) / 6).clamp(58.0, 92.0) : 58.0;
    final grid = [
      Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 4, gutter, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.month(month), maxLines: 1, overflow: TextOverflow.ellipsis, style: serif(38, color: t.monthInk(month), height: 1.2)),
            Text(span, style: sans(14.5, color: t.sub, height: 1.4)),
          ])),
          Text(app.num(year), style: sans(24, w: 750, width: 110, color: t.text, height: 1.4)),
        ]),
      ),
      TibebBand(month: month, height: 18),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: Center(child: Text(app.weekdayShort((app.weekStart - 1 + i) % 7 + 1), style: sans(13, w: 600, color: t.sub)))),
        ]),
      ),
      const SizedBox(height: 6),
      AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: cell * rowsFor(year, month, app.weekStart),
        child: PageView.builder(
          key: _grid,
          controller: _pages,
          onPageChanged: _turned,
          itemCount: 400 * 13,
          itemBuilder: (_, p) => OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: cell * 6,
            child: _MonthGrid(year: _firstYear + p ~/ 13, month: p % 13 + 1, selected: selected, cell: cell, onTap: (d) {
              HapticFeedback.selectionClick();
              setState(() => selected = d);
            }),
          ),
        ),
      ),
    ];
    final day = [
      Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 18, 8, 14),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${app.weekday(selected)}, ${app.short(selected)}', style: serif(21, color: t.text, height: 1.35)),
            Text([app.greg(selected), if (app.layers.contains('islamic')) app.hijri(selected)].nonNulls.join('  ·  '), style: sans(14, color: t.sub, height: 1.4)),
          ])),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: t.monthFill(month), foregroundColor: onColor(t.monthFill(month))),
            tooltip: app.t('addEvent'),
            onPressed: () => editEvent(context, date: selected),
            icon: const Icon(Icons.add_rounded),
          ),
        ]),
      ),
      DayDetails(selected),
    ];
    final ofMonth = context.wide ? app.almanac.holidaysOf(year).where((h) => h.date.month == month).toList() : const <Holiday>[];
    const pad = EdgeInsets.only(bottom: 96);
    return context.wide
        ? LayoutBuilder(builder: (context, c) => Row(children: [
            // A whole width: the pages would otherwise drift by rounding.
            SizedBox(width: (c.maxWidth * 0.55).roundToDouble(), child: ListView(padding: pad, children: grid)),
            Expanded(child: ListView(padding: pad, children: [
              ...day,
              if (ofMonth.isNotEmpty) SectionTitle(app.t('holidays')),
              for (final h in ofMonth) HolidayRow(h, onTap: () => setState(() => selected = h.date)),
            ])),
          ]))
        : ListView(padding: pad, children: [...grid, ...day]);
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.year, required this.month, required this.selected, required this.cell, required this.onTap});
  final int year, month;
  final EthDate selected;
  final double cell;
  final ValueChanged<EthDate> onTap;

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, today = app.today;
    final offset = (EthDate(year, month, 1).weekday - app.weekStart) % 7;
    final days = EthDate.daysInMonth(year, month), rows = (offset + days + 6) ~/ 7;
    final fill = t.monthFill(month), accent = t.monthInk(month);
    final holidays = {for (final h in app.almanac.holidaysOf(year).reversed) h.jdn: h};

    Widget dayCell(int day) {
      final d = EthDate(year, month, day), j = d.jdn, h = holidays[j];
      final isToday = d == today, isSel = d == selected;
      final fast = app.almanac.fastOn(d);
      final events = app.events.where((e) => e.occursOn(j)).take(3).toList();
      final off = h?.def.isPublic ?? false;
      final fg = isToday ? onColor(fill) : (h != null ? accent : t.text);
      return Semantics(
        button: true,
        selected: isSel,
        label: [app.weekday(d), app.short(d), app.greg(d), h?.def.name.of(app.lang), if (fast != null) app.fastLabel(fast), for (final e in events) e.title].nonNulls.join(', '),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(d),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isToday ? fill : (off ? fill.withValues(alpha: t.dark ? 0.24 : 0.18) : null),
              borderRadius: BorderRadius.circular(14),
              border: isSel ? Border.all(color: t.text, width: 2) : null,
            ),
            child: Stack(alignment: Alignment.center, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(app.num(day), style: app.geez ? serif(18, color: fg, height: 1.2) : sans(20, w: isToday || h != null ? 800 : 550, color: fg, height: 1.2)),
                Text('${d.gregorian.day}', style: sans(11, w: 500, color: isToday ? fg : t.sub, height: 1.25)),
              ])),
              // A thread along the bottom marks the days of a long fast.
              if (fast != null && fast.isSeason && !isToday)
                Positioned(bottom: 3, child: Container(width: 14, height: 2.5, decoration: BoxDecoration(color: fill.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2)))),
              if (events.isNotEmpty)
                Positioned(top: 5, right: 6, child: Row(children: [
                  for (final e in events) Container(width: 5, height: 5, margin: const EdgeInsets.only(left: 2), decoration: BoxDecoration(color: isToday ? fg : Color(e.color), shape: BoxShape.circle)),
                ])),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(children: [
        for (var r = 0; r < rows; r++)
          SizedBox(height: cell, child: Row(children: [
            for (var c = 0; c < 7; c++)
              Expanded(child: switch (r * 7 + c - offset + 1) { final n when n >= 1 && n <= days => SizedBox.expand(child: dayCell(n)), _ => const SizedBox() }),
          ])),
      ]),
    );
  }
}

/// The year as an adey flower: thirteen petals, one per month. Tap to open.
class _YearView extends StatelessWidget {
  const _YearView({required this.year, required this.onYear, required this.onMonth});
  final int year;
  final ValueChanged<int> onYear, onMonth;

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, today = app.today, b = BahireHasab(year);
    final leap = EthDate.isLeap(year);
    final flower = [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(tooltip: '${year - 1}', onPressed: () => onYear(year - 1), icon: Icon(Icons.chevron_left_rounded, size: 32, color: t.text)),
        SizedBox(width: 170, child: Column(children: [
          FittedBox(child: Text(app.num(year), style: sans(44, w: 850, width: 112, color: t.text, height: 1.15))),
          Text(CalendarData.instance.evangelists[app.lang]![b.evangelist], style: sans(14.5, color: t.sub)),
        ])),
        IconButton(tooltip: '${year + 1}', onPressed: () => onYear(year + 1), icon: Icon(Icons.chevron_right_rounded, size: 32, color: t.text)),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: LayoutBuilder(builder: (context, c) {
          final size = c.maxWidth.clamp(0.0, 440.0);
          final g = FlowerGeometry(Offset(size / 2, size / 2), size / 2 * 0.96);
          return Center(
            child: SizedBox.square(
              dimension: size,
              child: GestureDetector(
                onTapUp: (d) {
                  final m = g.hit(d.localPosition);
                  if (m != null) {
                    HapticFeedback.lightImpact();
                    onMonth(m);
                  }
                },
                child: Stack(children: [
                  Positioned.fill(child: CustomPaint(painter: FlowerPainter(colors: CalendarData.instance.monthColors, heart: t.text, highlight: year == today.year ? today.month : null, ring: t.text))),
                  for (var m = 1; m <= 13; m++) _petalLabel(app, g, m, t),
                  Center(child: Text(app.num(EthDate.daysInYear(year)), style: sans(17, w: 800, color: t.bg))),
                ]),
              ),
            ),
          );
        }),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: gutter),
        child: Text(leap ? '${app.month(13)} ${app.num(6)}' : '${app.month(13)} ${app.num(5)}', textAlign: TextAlign.center, style: sans(14, color: t.sub)),
      ),
      const SizedBox(height: 8),
    ];
    final months = [for (var m = 1; m <= 13; m++) _MonthLine(year: year, month: m, onTap: () => onMonth(m))];
    const pad = EdgeInsets.only(bottom: 96);
    return context.wide
        ? Row(children: [Expanded(child: ListView(padding: pad, children: flower)), Expanded(child: ListView(padding: pad, children: months))])
        : ListView(padding: pad, children: [...flower, ...months]);
  }

  Widget _petalLabel(AppState app, FlowerGeometry g, int m, Tone t) {
    final a = FlowerGeometry.angle(m), r = g.radius * (m == 13 ? 0.43 : 0.7);
    final pos = g.center + Offset.fromDirection(a, r);
    // Text runs along its petal, flipped on the left so it never hangs upside down.
    final flip = a > 1.5708 && a < 4.7124;
    final w = g.radius * (m == 13 ? 0.22 : 0.52);
    return Positioned(
      left: pos.dx - w / 2,
      top: pos.dy - 12,
      width: w,
      height: 24,
      child: Transform.rotate(
        angle: flip ? a + 3.14159 : a,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(m == 13 ? app.num(13) : app.month(m), semanticsLabel: app.month(m), style: serif(15, color: onColor(t.monthFill(m)))),
        ),
      ),
    );
  }
}

/// One month as a line of dots, with its holidays standing out.
class _MonthLine extends StatelessWidget {
  const _MonthLine({required this.year, required this.month, required this.onTap});
  final int year, month;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    final first = EthDate(year, month, 1).jdn;
    final names = {for (final h in app.almanac.holidaysOf(year)) if (h.def.isPublic && h.date.month == month) h.jdn - first: h.def.name.of(app.lang)};
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: gutter, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(app.month(month), style: serif(17, color: t.monthInk(month))),
            const SizedBox(width: 12),
            Expanded(child: Text(names.values.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: sans(13, color: t.sub))),
          ]),
          const SizedBox(height: 7),
          SizedBox(height: 10, width: double.infinity, child: CustomPaint(painter: _LinePainter(
            EthDate.daysInMonth(year, month), app.today.jdn - first, names.keys.toSet(), t.monthFill(month), t.text, t.off))),
        ]),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.days, this.today, this.holidays, this.fill, this.text, this.off);
  final int days, today;
  final Set<int> holidays;
  final Color fill, text, off;
  @override
  void paint(Canvas canvas, Size s) {
    final step = s.width / 30;
    for (var i = 0; i < days; i++) {
      final hol = holidays.contains(i);
      canvas.drawCircle(Offset(step * i + 4, 5), hol || i == today ? 4.6 : 2.6, Paint()..color = i == today ? text : (hol ? fill : (i < today ? Color.lerp(off, text, 0.45)! : off)));
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.today != today || o.days != days || o.fill != fill || o.off != off || o.holidays.length != holidays.length;
}
