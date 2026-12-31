import 'package:flutter/cupertino.dart' show CupertinoPicker, FixedExtentScrollController;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/eth_date.dart';

const gutter = 20.0;

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.top = 32});
  final String text;
  final Widget? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(gutter, top, gutter, 10),
    child: Row(children: [
      Expanded(child: Semantics(header: true, child: Text(text, style: serif(20, color: context.tone.text)))),
      ?trailing,
    ]),
  );
}

/// A small segmented switch.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.values, required this.selected, required this.label, required this.onChanged, this.expand = false});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final bool expand;
  @override
  Widget build(BuildContext context) {
    final t = context.tone;
    Widget item(T v) {
      final on = v == selected;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged(v);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            alignment: expand ? Alignment.center : null,
            decoration: BoxDecoration(color: on ? t.text : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Text(label(v), maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(13.5, w: 600, color: on ? t.bg : t.sub)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: t.line.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(13)),
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [
        for (final v in values) expand ? Expanded(child: item(v)) : Flexible(child: item(v)),
      ]),
    );
  }
}

class Choice<T> extends StatelessWidget {
  const Choice({super.key, required this.values, required this.selected, required this.label, required this.onChanged});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final t = context.tone;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final v in values)
        Semantics(
          button: true,
          selected: v == selected,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: v == selected ? t.text : t.surface,
                border: Border.all(color: v == selected ? t.text : t.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(label(v), style: sans(14, w: 600, color: v == selected ? t.bg : t.text)),
            ),
          ),
        ),
    ]);
  }
}

/// A tappable settings-style row.
class RowTile extends StatelessWidget {
  const RowTile({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.onTap});
  final String title;
  final String? subtitle;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: gutter, vertical: 14),
      child: Row(children: [
        if (leading != null) ...[leading!, const SizedBox(width: 14)],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: sans(16, w: 600, color: context.tone.text)),
            if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle!, style: sans(13.5, color: context.tone.sub, height: 1.35))),
          ]),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ]),
    ),
  );
}

/// A square with a day number in it, used by every list of dates.
class DayBadge extends StatelessWidget {
  const DayBadge({super.key, required this.text, required this.color, this.size = 44});
  final String text;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.28)),
    child: FittedBox(child: Text(text, style: sans(19, w: 800, color: onColor(color)))),
  );
}

/// Three wheels: day, month, year, with the Gregorian date kept in view.
Future<EthDate?> pickEthDate(BuildContext context, EthDate initial) => showModalBottomSheet<EthDate>(
  context: context,
  builder: (_) => _DateSheet(initial),
);

class _DateSheet extends StatefulWidget {
  const _DateSheet(this.initial);
  final EthDate initial;
  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  static const _firstYear = 1800, _years = 400;
  late int y = widget.initial.year, m = widget.initial.month, d = widget.initial.day;
  late final _dc = FixedExtentScrollController(initialItem: d - 1);
  late final _mc = FixedExtentScrollController(initialItem: m - 1);
  late final _yc = FixedExtentScrollController(initialItem: y - _firstYear);

  @override
  void dispose() {
    _dc.dispose();
    _mc.dispose();
    _yc.dispose();
    super.dispose();
  }

  void _set({int? year, int? month, int? day}) => setState(() {
    y = year ?? y;
    m = month ?? m;
    d = day ?? d;
    final max = EthDate.daysInMonth(y, m);
    if (d > max) {
      d = max;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _dc.jumpToItem(d - 1);
      });
    }
  });

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, date = EthDate(y, m, d);
    Widget wheel(FixedExtentScrollController c, int count, String Function(int) text, ValueChanged<int> on, {int flex = 2}) => Expanded(
      flex: flex,
      child: CupertinoPicker.builder(
        scrollController: c,
        itemExtent: 44,
        selectionOverlay: Container(
          decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: t.line, width: 1.5)))),
        onSelectedItemChanged: on,
        childCount: count,
        itemBuilder: (_, i) => Center(child: Text(text(i), style: sans(20, w: 600, color: t.text))),
      ),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(app.weekday(date), style: serif(22, color: t.text)),
          const SizedBox(height: 4),
          Text(app.greg(date), style: sans(15, color: t.sub)),
          SizedBox(height: 220, child: Row(children: [
            wheel(_dc, EthDate.daysInMonth(y, m), (i) => app.num(i + 1), (i) => _set(day: i + 1)),
            wheel(_mc, 13, (i) => app.month(i + 1), (i) => _set(month: i + 1), flex: 3),
            wheel(_yc, _years, (i) => app.num(_firstYear + i), (i) => _set(year: _firstYear + i)),
          ])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () {
                final n = app.today;
                _dc.jumpToItem(0);
                _yc.jumpToItem(n.year - _firstYear);
                _mc.jumpToItem(n.month - 1);
                _set(year: n.year, month: n.month, day: n.day);
                WidgetsBinding.instance.addPostFrameCallback((_) => _dc.jumpToItem(n.day - 1));
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
              child: Text(app.t('today')),
            )),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, date), child: Text(app.t('done')))),
          ]),
        ]),
      ),
    );
  }
}

/// Hour, minute and part of the day on the Ethiopian clock.
Future<int?> pickEthTime(BuildContext context, int initial) => showModalBottomSheet<int>(
  context: context,
  builder: (_) => _TimeSheet(initial),
);

class _TimeSheet extends StatefulWidget {
  const _TimeSheet(this.initial);
  final int initial;
  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late var time = EthTime.fromMinutes(widget.initial);
  // Hours run 12, 1, 2 ... 5 then 6 ... 11 so each period reads in order.
  late final _h = FixedExtentScrollController(initialItem: time.hour % 12);
  late final _m = FixedExtentScrollController(initialItem: time.minute ~/ 5);

  @override
  void dispose() {
    _h.dispose();
    _m.dispose();
    super.dispose();
  }

  /// The hour already decides day half; keep the period consistent with it.
  void _apply({int? hour, int? minute, int? period}) => setState(() {
    var h = hour ?? time.hour, p = period ?? time.period;
    final late6 = h % 12 >= 6;
    if (period != null && (p.isOdd != late6)) {
      h = (h % 12 + 6) % 12;
      WidgetsBinding.instance.addPostFrameCallback((_) => _h.jumpToItem(h));
    } else if (hour != null && p.isOdd != late6) {
      p = late6 ? p + 1 : p - 1;
    }
    time = EthTime(h % 12 == 0 ? 12 : h % 12, minute ?? time.minute, p);
  });

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, mins = time.minutes;
    Widget wheel(FixedExtentScrollController c, int count, String Function(int) text, ValueChanged<int> on) => Expanded(
      child: CupertinoPicker.builder(
        scrollController: c, itemExtent: 48, onSelectedItemChanged: on, childCount: count,
        selectionOverlay: Container(decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: t.line, width: 1.5)))),
        itemBuilder: (_, i) => Center(child: Text(text(i), style: sans(26, w: 650, color: t.text))),
      ));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(app.time(mins), style: serif(24, color: t.text)),
          const SizedBox(height: 4),
          Text(TimeOfDay(hour: mins ~/ 60, minute: mins % 60).format(context), style: sans(15, color: t.sub)),
          SizedBox(height: 190, child: Row(children: [
            wheel(_h, 12, (i) => '${i == 0 ? 12 : i}', (i) => _apply(hour: i == 0 ? 12 : i)),
            wheel(_m, 12, (i) => (i * 5).toString().padLeft(2, '0'), (i) => _apply(minute: i * 5)),
          ])),
          const SizedBox(height: 8),
          Segments<int>(values: const [0, 1, 2, 3], selected: time.period, label: app.period, expand: true, onChanged: (p) => _apply(period: p)),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context, mins), child: Text(app.t('done')))),
        ]),
      ),
    );
  }
}

/// Field that opens a picker.
class PickField extends StatelessWidget {
  const PickField({super.key, required this.label, required this.value, this.detail, required this.onTap});
  final String label, value;
  final String? detail;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = context.tone;
    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: t.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Otherwise the keyboard comes back when the picker closes.
          FocusManager.instance.primaryFocus?.unfocus();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: sans(12.5, w: 600, color: t.sub)),
              const SizedBox(height: 3),
              Text(value, style: sans(17, w: 650, color: t.text)),
              if (detail != null) Text(detail!, style: sans(13, color: t.sub)),
            ])),
            Icon(Icons.unfold_more_rounded, color: t.sub),
          ]),
        ),
      ),
    );
  }
}
