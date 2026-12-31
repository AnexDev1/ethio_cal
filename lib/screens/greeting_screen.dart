import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/almanac.dart';
import '../core/calendar/calendar_data.dart';
import '../ui/common.dart';
import '../ui/paint.dart';
import 'share_day.dart';

/// Makes a holiday card: greeting, woven pattern, colour and a name.
class GreetingScreen extends StatefulWidget {
  const GreetingScreen({super.key, this.initial});
  final Holiday? initial;
  @override
  State<GreetingScreen> createState() => _GreetingScreenState();
}

class _GreetingScreenState extends State<GreetingScreen> {
  final _key = GlobalKey(), _name = TextEditingController();
  late final List<Holiday> _options = () {
    final app = context.appRead;
    final list = app.almanac.upcoming(app.today, count: 60).where((h) => h.def.greeting != null).take(16).toList();
    if (widget.initial != null) list.removeWhere((h) => h.def.id == widget.initial!.def.id);
    return [?widget.initial, ...list];
  }();
  late Holiday holiday = _options.first;
  late int look = holiday.date.month;
  bool _dark = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('greeting'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(gutter, 4, gutter, 24), children: [
        Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(
            aspectRatio: 4 / 5,
            child: RepaintBoundary(key: _key, child: GreetingCard(holiday: holiday, look: look, dark: _dark, name: _name.text.trim())))))),
        const SizedBox(height: 20),
        SizedBox(height: 46, child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _options.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final h = _options[i], on = h == holiday;
            return ChoiceChip(
              label: Text(h.def.name.of(app.lang)),
              labelStyle: sans(14, w: 600, color: on ? t.bg : t.text),
              selected: on, showCheckmark: false, selectedColor: t.text, backgroundColor: t.surface,
              side: BorderSide(color: on ? t.text : t.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (_) => setState(() {
                holiday = h;
                look = h.date.month;
              }));
          })),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var m = 1; m <= 13; m++)
              Semantics(button: true, selected: look == m, label: app.month(m), child: GestureDetector(
                onTap: () => setState(() => look = m),
                child: Container(
                  width: 48, margin: const EdgeInsets.only(right: 8),
                  clipBehavior: Clip.antiAlias,
                  foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: look == m ? t.text : Colors.transparent, width: 3)),
                  decoration: BoxDecoration(color: t.monthFill(m), borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: TibebBand(month: m, height: 22, on: t.monthFill(m))))),
          ]))),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: app.t(_dark ? 'light' : 'dark'),
            onPressed: () => setState(() => _dark = !_dark),
            icon: Icon(_dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: t.text)),
        ]),
        const SizedBox(height: 14),
        TextField(controller: _name, maxLength: 40, style: sans(16, color: t.text), decoration: InputDecoration(hintText: app.t('yourName'), counterText: ''), onChanged: (_) => setState(() {})),
      ]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(onPressed: () => shareBoundary(_key, holiday.def.id), icon: const Icon(Icons.ios_share_rounded), label: Text(app.t('share')))),
    );
  }
}

class GreetingCard extends StatelessWidget {
  const GreetingCard({super.key, required this.holiday, required this.look, required this.dark, required this.name});
  final Holiday holiday;
  final int look;
  final bool dark;
  final String name;
  @override
  Widget build(BuildContext context) {
    final app = context.app, colour = CalendarData.instance.monthColors[look - 1];
    final bg = dark ? const Color(0xFF1C1410) : colour;
    final on = dark ? const Color(0xFFF7EFE6) : onColor(colour);
    return FittedBox(
      child: SizedBox(width: 320, height: 400, child: ColoredBox(color: bg, child: Stack(children: [
        // The cloth: a tall woven panel top and bottom, like the hem of a netela.
        Positioned(top: 0, left: 0, right: 0, height: 100, child: CustomPaint(painter: _Cloth(look, dark ? colour : on, bg))),
        Positioned(bottom: 0, left: 0, right: 0, height: 50, child: CustomPaint(painter: _Cloth(look, dark ? colour : on, bg, rows: 9))),
        Positioned.fill(top: 106, bottom: 56, left: 24, right: 24, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 272, child: Text(holiday.def.greeting!.of(app.lang), textAlign: TextAlign.center, style: serif(29, color: on, height: 1.42))))),
          const SizedBox(height: 14),
          Text('${app.short(holiday.date)}, ${app.num(holiday.date.year)}', style: sans(15, w: 600, color: on)),
          if (name.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: serif(18, w: 500, color: on))),
        ])),
      ]))),
    );
  }
}

class _Cloth extends CustomPainter {
  _Cloth(this.month, this.on, this.bg, {this.rows = 17});
  final int month, rows;
  final Color on, bg;
  @override
  void paint(Canvas c, Size s) => paintTibeb(c, Offset.zero & s, month, on, Color.lerp(bg, on, 0.4)!, Color.lerp(bg, on, 0.72)!, rows: rows);
  @override
  bool shouldRepaint(_Cloth o) => o.month != month || o.on != on || o.bg != bg;
}
