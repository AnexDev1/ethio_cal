import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/eth_date.dart';
import '../screens/event_editor.dart';
import '../ui/common.dart';

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.unit);
  final String value, unit;
  @override
  Widget build(BuildContext context) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: sans(54, w: 850, width: 108, color: context.tone.text, height: 1.1))),
    Text(unit, style: sans(15, w: 600, color: context.tone.sub)),
  ]));
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Text(label, style: sans(15, color: context.tone.sub))),
      if (value.isNotEmpty) ...[
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.end, style: sans(16, w: 650, color: context.tone.text))),
      ],
    ]));
}

String _grouped(int n) => '$n'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

class AgeScreen extends StatefulWidget {
  const AgeScreen({super.key});
  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen> {
  late EthDate born = EthDate(context.appRead.today.year - 25, 1, 1);
  @override
  Widget build(BuildContext context) {
    final app = context.app, today = app.today, future = born.compareTo(today) > 0;
    final a = ethiopianAge(born, future ? born : today);
    final next = CalEvent(id: '', title: '', date: born, repeat: 'yearly').nextOn(today.jdn)!;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('age'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 32), children: [
        PickField(label: app.t('born'), value: app.full(born), detail: app.greg(born), onTap: () async {
          final d = await pickEthDate(context, born);
          if (d != null) setState(() => born = d);
        }),
        const SizedBox(height: 28),
        Row(children: [_Figure(app.num(a.years), app.t('years')), _Figure(app.num(a.months), app.t('months')), _Figure(app.num(a.days), app.t('days'))]),
        const SizedBox(height: 20),
        const Divider(),
        _Fact(app.t('bornOn', {'d': app.weekday(born)}), ''),
        const Divider(),
        _Fact(app.t('daysLived'), _grouped(future ? 0 : today.jdn - born.jdn)),
        const Divider(),
        _Fact(app.t('nextBirthday'), '${app.weekday(EthDate.fromJdn(next))}\n${app.relative(next - today.jdn)}'),
        const SizedBox(height: 20),
        OutlinedButton(onPressed: () => editEvent(context, date: born, repeat: 'yearly'), child: Text(app.t('saveBirthday'))),
      ]),
    );
  }
}

class BetweenScreen extends StatefulWidget {
  const BetweenScreen({super.key});
  @override
  State<BetweenScreen> createState() => _BetweenScreenState();
}

class _BetweenScreenState extends State<BetweenScreen> {
  late EthDate from = context.appRead.today;
  late EthDate to = context.appRead.almanac.upcoming(from.addDays(1), count: 1, publicOnly: true).first.date;
  @override
  Widget build(BuildContext context) {
    final app = context.app, days = (to.jdn - from.jdn).abs(), a = ethiopianAge(from, to);
    Widget field(String key, EthDate v, ValueChanged<EthDate> set) => PickField(label: app.t(key), value: '${app.weekday(v)}, ${app.full(v)}', detail: app.greg(v), onTap: () async {
      final d = await pickEthDate(context, v);
      if (d != null) setState(() => set(d));
    });
    return Scaffold(
      appBar: AppBar(title: Text(app.t('between'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 32), children: [
        field('from', from, (d) => from = d),
        const SizedBox(height: 12),
        field('to', to, (d) => to = d),
        const SizedBox(height: 28),
        Row(children: [_Figure(geezOr(app, days), app.t('days'))]),
        const SizedBox(height: 20),
        const Divider(),
        _Fact(app.t('weeks'), '${app.num(days ~/ 7)}  +  ${app.num(days % 7)} ${app.t('days')}'),
        const Divider(),
        _Fact('${app.t('years')}, ${app.t('months')}, ${app.t('days')}', '${app.num(a.years)}, ${app.num(a.months)}, ${app.num(a.days)}'),
      ]),
    );
  }

  String geezOr(AppState app, int n) => app.geez ? toGeez(n) : _grouped(n);
}

class GeezScreen extends StatefulWidget {
  const GeezScreen({super.key});
  @override
  State<GeezScreen> createState() => _GeezScreenState();
}

class _GeezScreenState extends State<GeezScreen> {
  late final _in = TextEditingController(text: '${context.appRead.today.year}');
  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  void _append(String c) {
    final onlyGeez = _in.text.isEmpty || fromGeez(_in.text) != null;
    setState(() => _in.text = onlyGeez ? _in.text + c : c);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, text = _in.text.trim(), n = int.tryParse(text), back = fromGeez(text);
    final out = n != null && n > 0 && n <= 99999999 ? toGeez(n) : (back == null ? '–' : _grouped(back));
    return Scaffold(
      appBar: AppBar(title: Text(app.t('geezTool'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 32), children: [
        TextField(controller: _in, keyboardType: TextInputType.number, style: sans(24, w: 650, color: t.text), decoration: InputDecoration(hintText: app.t('number'), suffixIcon: IconButton(tooltip: app.t('delete'), icon: const Icon(Icons.backspace_outlined), onPressed: () => setState(() => _in.text = _in.text.isEmpty ? '' : _in.text.substring(0, _in.text.length - 1)))), onChanged: (_) => setState(() {})),
        Padding(padding: const EdgeInsets.symmetric(vertical: 28), child: FittedBox(fit: BoxFit.scaleDown, child: SelectableText(out, style: serif(64, color: context.accent, height: 1.3)))),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 10000])
            SizedBox(width: 60, child: Material(
              color: t.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: t.line)), clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: () => _append(toGeez(v)), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(children: [
                Text(toGeez(v), style: serif(22, color: t.text)), Text('$v', style: sans(12, color: t.sub))]))))),
        ]),
      ]),
    );
  }
}
