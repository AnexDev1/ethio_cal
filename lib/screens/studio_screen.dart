import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_state.dart';
import '../app/native.dart';
import '../app/theme.dart';
import '../ui/common.dart';

const kindNames = {
  'TODAY': 'wToday', 'MONTH': 'wMonth', 'CLOCK': 'wClock', 'HOLIDAY': 'wHoliday', 'YEAR': 'wYear', 'DUAL': 'wDual', 'FASTING': 'wFasting',
  'AGENDA': 'wAgenda', 'EVENT': 'wEvent', 'GEEZ': 'wGeez', 'DATE': 'wDate', 'DAY': 'wDay', 'PROGRESS_ETH': 'wEth', 'PROGRESS_GREG': 'wGreg',
};
const _classicKinds = ['DATE', 'PROGRESS_ETH', 'PROGRESS_GREG', 'DAY'];
String themeName(AppState app, String theme) => app.t(theme == 'month' ? 'monthColor' : theme);

/// The real widget, drawn by Android at this exact size and style.
class WidgetPreview extends StatefulWidget {
  const WidgetPreview({super.key, required this.id, required this.style, required this.w, required this.h});
  final String id;
  final WidgetStyle style;
  final double w, h;
  @override
  State<WidgetPreview> createState() => _WidgetPreviewState();
}

class _WidgetPreviewState extends State<WidgetPreview> {
  Uint8List? _png;
  String? _shown;

  Future<void> _load(String key) async {
    _shown = key;
    final png = await Native.preview(widget.id, widget.style, widget.w, widget.h, MediaQuery.devicePixelRatioOf(context).clamp(1.5, 3));
    if (mounted && _shown == key && png != null) setState(() => _png = png);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final key = '${widget.id}${widget.style.encode()}${widget.w}x${widget.h}${app.lang}${app.geez}${app.weekStart}${app.layers}${app.hijriAdjust}${app.zone}${app.events.length}';
    if (key != _shown) {
      // The renderer reads synced settings, so make sure they have landed first.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || key == _shown) return;
        await app.flush();
        if (mounted) _load(key);
      });
    }
    return SizedBox(
      width: widget.w,
      height: widget.h,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _png == null ? const SizedBox() : Image.memory(_png!, key: ValueKey(_png.hashCode), width: widget.w, height: widget.h, fit: BoxFit.fill, gaplessPlayback: true),
      ),
    );
  }
}

/// A stand-in for wallpaper, so glass styles have something to show through.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child, this.radius = 22});
  final Widget child;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final m = context.app.today.month, c = context.tone.monthFill(m);
    final deep = Color.lerp(c, const Color(0xFF14100D), 0.62)!, mid = Color.lerp(c, const Color(0xFF14100D), 0.25)!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(painter: _HillsPainter(mid, deep, Color.lerp(c, Colors.white, 0.45)!), child: child),
    );
  }
}

/// Highland ridges at dusk.
class _HillsPainter extends CustomPainter {
  _HillsPainter(this.mid, this.deep, this.sky);
  final Color mid, deep, sky;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = sky);
    canvas.drawCircle(Offset(s.width * 0.78, s.height * 0.26), 26, Paint()..color = Colors.white.withValues(alpha: 0.75));
    void ridge(double top, double amp, Color c, double phase) {
      final p = Path()..moveTo(0, s.height);
      for (var i = 0; i <= 12; i++) {
        final x = s.width * i / 12, k = ((i * 7 + phase * 5) % 5) / 5;
        // Flat-topped ambas rather than peaks.
        p.lineTo(x, s.height * top - amp * (i.isEven ? k : (((i - 1) * 7 + phase * 5) % 5) / 5));
      }
      canvas.drawPath(p..lineTo(s.width, s.height)..close(), Paint()..color = c);
    }

    ridge(0.56, 38, Color.lerp(sky, mid, 0.55)!, 1);
    ridge(0.72, 34, mid, 2);
    ridge(0.9, 28, deep, 3);
  }

  @override
  bool shouldRepaint(_HillsPainter o) => o.mid != mid;
}

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, required this.active});

  /// Whether this tab is showing; placed widgets are re-read each time.
  final bool active;
  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> with WidgetsBindingObserver {
  List<CatalogEntry> _catalog = const [];
  List<PlacedWidget> _placed = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didUpdateWidget(StudioScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    final c = _catalog.isEmpty ? await Native.catalog() : _catalog, p = await Native.placed();
    if (!mounted) return;
    setState(() {
      _catalog = c;
      _placed = p;
    });
  }

  Future<void> _edit(CatalogEntry e, {PlacedWidget? placed}) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => WidgetEditor(entry: e, placed: placed)));
    _refresh();
  }

  Widget _fresh(AppState app, Tone t, CatalogEntry e) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Tile(entry: e, style: e.defaultStyle, height: (e.h * 0.86 + 44).clamp(150, 330), pad: 22, wide: true, onTap: () => _edit(e)),
        const SizedBox(height: 8),
        Text(app.t(kindNames[e.kind]!), style: sans(16, w: 650, color: t.text)),
      ]);

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    if (!Native.available) {
      return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text(app.t('androidOnly'), textAlign: TextAlign.center, style: serif(19, color: t.text, height: 1.4))));
    }
    final byId = {for (final e in _catalog) e.id: e};
    final fresh = _catalog.where((e) => !_classicKinds.contains(e.kind)).toList();
    final across = context.wide ? 2 : 1;
    final placed = _placed.where((p) => byId.containsKey(p.id)).toList();
    return SafeArea(
      bottom: false,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 20, gutter, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t('widgets'), style: serif(34, color: t.text)),
            const SizedBox(height: 6),
            Text(app.t('studioIntro'), style: sans(16, color: t.sub, height: 1.4)),
          ]))),
        if (placed.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionTitle(app.t('onHome'), top: 24)),
          SliverToBoxAdapter(child: SizedBox(height: 132, child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: gutter),
            scrollDirection: Axis.horizontal,
            itemCount: placed.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final p = placed[i], e = byId[p.id]!;
              return _Tile(entry: e, style: p.style ?? e.defaultStyle, height: 132, pad: 14, onTap: () => _edit(e, placed: p));
            }))),
        ],
        SliverToBoxAdapter(child: SectionTitle(app.t('newWidgets'))),
        SliverList.builder(
          itemCount: (fresh.length / across).ceil(),
          itemBuilder: (_, row) => Padding(
            padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = row * across; i < (row + 1) * across; i++) ...[
                if (i % across > 0) const SizedBox(width: 16),
                Expanded(child: i < fresh.length ? _fresh(app, t, fresh[i]) : const SizedBox()),
              ],
            ]))),
        SliverToBoxAdapter(child: SectionTitle(app.t('classics'), top: 12)),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 6), child: Text(app.t('classicsAbout'), style: sans(15, color: t.sub, height: 1.4)))),
        for (final k in _classicKinds)
          SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(gutter, 16, gutter, 8), child: Text(app.t(kindNames[k]!), style: sans(16, w: 650, color: t.text))),
            SizedBox(height: 148, child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: gutter),
              scrollDirection: Axis.horizontal,
              children: [for (final e in _catalog.where((e) => e.kind == k)) Padding(padding: const EdgeInsets.only(right: 12), child: _Tile(entry: e, style: e.defaultStyle, height: 148, pad: 16, onTap: () => _edit(e)))])),
          ])),
        const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entry, required this.style, required this.height, required this.pad, required this.onTap, this.wide = false});
  final CatalogEntry entry;
  final WidgetStyle style;
  final double height, pad;
  final bool wide;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Semantics(
      button: true,
      label: '${app.t(kindNames[entry.kind]!)}, ${themeName(app, style.theme)}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Backdrop(child: SizedBox(
          height: height,
          width: wide ? double.infinity : (height - pad * 2) * entry.w / entry.h + pad * 2,
          child: Padding(padding: EdgeInsets.all(pad), child: FittedBox(child: WidgetPreview(id: entry.id, style: style, w: entry.w, h: entry.h)))))),
    );
  }
}

/// Style a widget, then place it, or restyle one already on the home screen.
class WidgetEditor extends StatefulWidget {
  const WidgetEditor({super.key, required this.entry, this.placed, this.onDone});
  final CatalogEntry entry;
  final PlacedWidget? placed;
  final VoidCallback? onDone;
  @override
  State<WidgetEditor> createState() => _WidgetEditorState();
}

class _WidgetEditorState extends State<WidgetEditor> {
  late WidgetStyle style = widget.placed?.style ?? widget.entry.defaultStyle;
  late (double, double) size = _closest();

  static const _sizes = <String, (double, double)>{'2×1': (170, 84), '2×2': (170, 180), '4×1': (340, 84), '4×2': (340, 180), '4×4': (340, 372)};

  /// The size button that this widget starts from.
  (double, double) _closest() {
    double off((double, double) s) => (s.$1 - widget.entry.w).abs() + (s.$2 - widget.entry.h).abs();
    return _sizes.values.reduce((a, b) => off(b) < off(a) ? b : a);
  }

  void _set(WidgetStyle s) {
    setState(() => style = s);
    if (widget.placed != null) Native.setStyle(widget.placed!.widgetId, s);
  }

  Future<void> _primary() async {
    HapticFeedback.mediumImpact();
    if (widget.onDone != null) return widget.onDone!();
    if (widget.placed != null) return Navigator.pop(context);
    final messenger = ScaffoldMessenger.of(context), app = context.appRead;
    await app.flush();
    if (!await Native.pin(widget.entry.id, style)) {
      messenger.showSnackBar(SnackBar(persist: false, duration: const Duration(seconds: 7), content: Text(app.t('pinUnsupported'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    Widget label(String s) => Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(s, style: sans(14, w: 650, color: t.sub)));
    final showsNumbers = !const ['DAY', 'PROGRESS_GREG', 'GEEZ', 'CLOCK'].contains(widget.entry.kind);
    return Scaffold(
      appBar: AppBar(title: Text(app.t(kindNames[widget.entry.kind]!))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          child: Backdrop(child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.36,
            width: double.infinity,
            child: Padding(padding: const EdgeInsets.all(18), child: FittedBox(fit: BoxFit.scaleDown, child: WidgetPreview(id: widget.entry.id, style: style, w: size.$1, h: size.$2)))))),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 20), children: [
          label(app.t('style')),
          Choice<String>(values: WidgetStyle.themes, selected: style.theme, label: (v) => themeName(app, v), onChanged: (v) => _set(style.copyWith(theme: v))),
          label(app.t('size')),
          Segments<(double, double)>(
            expand: true,
            values: _sizes.values.toList(),
            selected: size,
            label: (v) => _sizes.entries.firstWhere((e) => e.value == v).key,
            onChanged: (v) => setState(() => size = v)),
          label('${app.t('opacity')}  ${style.opacity}%'),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(trackHeight: 6, overlayShape: SliderComponentShape.noOverlay, activeTrackColor: context.accent, thumbColor: context.accent, inactiveTrackColor: t.line),
            child: Slider(value: style.opacity.toDouble(), max: 100, divisions: 20, label: '${style.opacity}%',
              onChanged: (v) => setState(() => style = style.copyWith(opacity: v.round())),
              onChangeEnd: (v) => _set(style.copyWith(opacity: v.round())))),
          if (showsNumbers) Padding(padding: const EdgeInsets.only(top: 14), child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(app.t('geezNumerals'), style: sans(16, w: 600, color: t.text)),
            value: style.geez ?? app.geez,
            onChanged: (v) => _set(style.copyWith(geez: v)))),
        ])),
      ]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: _primary,
          icon: Icon(widget.placed == null ? Icons.add_to_home_screen_rounded : Icons.check_rounded),
          label: Text(app.t(widget.placed == null ? 'addToHome' : 'done')))),
    );
  }
}

/// The screen behind the launcher's own "edit widget" button.
class WidgetConfigScreen extends StatefulWidget {
  const WidgetConfigScreen({super.key});
  @override
  State<WidgetConfigScreen> createState() => _WidgetConfigScreenState();
}

class _WidgetConfigScreenState extends State<WidgetConfigScreen> {
  late final Future<(PlacedWidget?, List<CatalogEntry>)> _target = () async {
    final r = (await Native.configTarget(), await Native.catalog());
    if (r.$1 == null) Native.configDone();
    return r;
  }();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _target,
    builder: (_, snap) {
      final p = snap.data?.$1;
      if (p == null) return const Scaffold();
      return WidgetEditor(entry: snap.data!.$2.firstWhere((e) => e.id == p.id), placed: p, onDone: Native.configDone);
    });
}
