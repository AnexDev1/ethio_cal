import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_state.dart';
import '../app/native.dart';
import '../app/strings.dart';
import '../app/theme.dart';
import '../ui/common.dart';
import '../ui/journey.dart';
import 'settings_screen.dart';
import 'studio_screen.dart';

const _cream = Color(0xFFFFF3DC);

/// First run: one landscape that moves from sunrise to evening as the pages
/// turn. Language, then widgets, then which days to show.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with TickerProviderStateMixin {
  final _pages = PageController();
  late final _rise = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 9));
  late final _scene = Listenable.merge([_pages, _rise, _loop]);
  ui.Image? _flower;
  List<CatalogEntry> _shown = const [];
  int _index = 0;

  /// Home screen widgets only exist on Android.
  late final _steps = [_language, if (Native.available) _widgets, _days];

  /// The part of the day for a page; evening always comes last.
  double get _page {
    final p = _pages.hasClients && _pages.position.haveDimensions ? _pages.page! : _index.toDouble();
    return (p * 2 / (_steps.length - 1)).clamp(0, 2);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bytes = await rootBundle.load('assets/icon/flower.png');
    final image = await decodeImageFromList(bytes.buffer.asUint8List());
    if (!mounted) return image.dispose();
    setState(() => _flower = image);
    final all = {for (final e in await Native.catalog()) e.id: e};
    if (mounted) setState(() => _shown = [for (final id in const ['TodayWidget', 'GeezWidget', 'MyHomeWidgetProvider']) ?all[id]]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _rise.value = 1;
      _loop.stop();
    } else {
      _rise.forward();
      if (!_loop.isAnimating) _loop.repeat();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _rise.dispose();
    _loop.dispose();
    _flower?.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0) return;
    if (i >= _steps.length) {
      context.appRead.update((s) => s.onboarded = true);
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(i);
    } else {
      _pages.animateToPage(i, duration: const Duration(milliseconds: 900), curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Meskerem's yellow, whatever the month, to match the sun. Side by side, the
    // status bar lies over sky and sheet at once, so the sheet is dark too.
    return Theme(
      data: buildTheme(context.wide ? Tone.night : context.tone, 1),
      child: Builder(builder: (context) {
        final app = context.app, t = context.tone, wide = context.wide, size = MediaQuery.sizeOf(context);
        final scene = GestureDetector(
          onHorizontalDragEnd: (d) => (d.primaryVelocity ?? 0).abs() < 200 ? null : _swipe(d.primaryVelocity! < 0 ? 1 : -1),
          child: AnimatedBuilder(
            animation: _scene,
            builder: (context, _) => CustomPaint(
              painter: JourneyPainter(page: _page, rise: _rise.value, time: _loop.value, flower: _flower),
              child: Stack(children: [_wordmark(app, wide), if (_steps.length > 2) _floating(context, wide)]),
            ),
          ),
        );
        final sheet = Material(
          color: t.bg,
          borderRadius: wide ? const BorderRadius.horizontal(left: Radius.circular(32)) : const BorderRadius.vertical(top: Radius.circular(32)),
          child: SafeArea(
            top: wide,
            left: false,
            minimum: const EdgeInsets.only(bottom: 16),
            child: Column(children: [
              Expanded(
                child: PageView(controller: _pages, onPageChanged: (i) => setState(() => _index = i), children: [for (final s in _steps) s(context, app, t)]),
              ),
              const SizedBox(height: 8),
              _Dots(count: _steps.length, index: _index),
              Padding(
                padding: const EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
                child: SizedBox(width: double.infinity, child: FilledButton(onPressed: () => _go(_index + 1), child: Text(app.t(_index == _steps.length - 1 ? 'start' : 'continue')))),
              ),
            ]),
          ),
        );
        return PopScope(
          canPop: _index == 0,
          onPopInvokedWithResult: (did, _) => did ? null : _go(_index - 1),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(systemNavigationBarColor: Colors.transparent),
            child: Scaffold(
              body: Stack(children: wide
                  ? [
                      Positioned(left: 0, top: 0, bottom: 0, width: size.width * 0.54 + _under, child: scene),
                      Positioned(right: 0, top: 0, bottom: 0, width: size.width * 0.46, child: sheet),
                    ]
                  : [
                      Positioned(left: 0, right: 0, top: 0, height: size.height * 0.48 + _under, child: scene),
                      Positioned(left: 0, right: 0, bottom: 0, height: size.height * 0.52, child: sheet),
                    ]),
            ),
          ),
        );
      }),
    );
  }

  void _swipe(int by) => _index + by < _steps.length ? _go(_index + by) : null;

  /// How far the scene runs under the sheet, to fill its round corners.
  static const _under = 32.0;

  /// The name in the sky, which leaves as the sun climbs.
  Widget _wordmark(AppState app, bool wide) {
    final v = Curves.easeOut.transform(((_rise.value - 0.35) / 0.65).clamp(0, 1)) * (1 - _page * 1.8).clamp(0.0, 1.0);
    if (v == 0) return const SizedBox();
    return Positioned(
      left: 24, right: wide ? 24 + _under : 24, top: 0,
      child: SafeArea(
        bottom: false,
        child: Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(-_page * 120, (1 - _rise.value) * 18),
            child: Column(children: [
              const SizedBox(height: 14),
              Text('ዛሬ', textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: serif(58, w: 800, color: _cream, height: 1.15)),
              Text('Zare', textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: sans(19, w: 700, width: 116, color: _cream, height: 1.1)),
            ]),
          ),
        ),
      ),
    );
  }

  /// Real widgets, drawn by Android in the chosen language.
  Widget _floating(BuildContext context, bool wide) {
    final away = (_page - 1).abs();
    // Built early and kept, so they are ready before the page arrives.
    if (_shown.length < 3) return const SizedBox();
    Widget card(CatalogEntry e, double phase, double from) => Transform.translate(
      offset: Offset((1 - _page) * from, math.sin((_loop.value + phase) * 2 * math.pi) * 4),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: const [BoxShadow(color: Color(0x47102A20), blurRadius: 26, offset: Offset(0, 12))]),
        child: WidgetPreview(id: e.id, style: e.defaultStyle, w: e.w, h: e.h),
      ),
    );
    final top = _shown[0], a = _shown[1], b = _shown[2];
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: SafeArea(
            bottom: false,
            child: Opacity(
              opacity: (1 - away * 1.6).clamp(0, 1),
              child: Padding(
                padding: wide ? const EdgeInsets.fromLTRB(28, 18, 28 + _under, 28) : const EdgeInsets.fromLTRB(28, 18, 28, 26 + _under),
                child: FittedBox(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    card(top, 0, 260),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: top.w,
                      child: FittedBox(child: Row(mainAxisSize: MainAxisSize.min, children: [card(a, 0.35, 380), const SizedBox(width: 14), card(b, 0.7, 520)])),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String s, Tone t) => Text(s, style: serif(26, color: t.text, height: 1.3));

  Widget _language(BuildContext context, AppState app, Tone t) => ListView(padding: const EdgeInsets.fromLTRB(gutter, 26, gutter, 8), children: [
    _heading(app.t('chooseLanguage'), t),
    const SizedBox(height: 16),
    for (final row in const [['am', 'om'], ['ti', 'en']])
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, l) in row.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: _LanguageCard(code: l, selected: app.lang == l, onTap: () {
                HapticFeedback.selectionClick();
                app.update((s) => s.lang = l);
              })),
            ],
          ]),
        ),
      ),
  ]);

  Widget _widgets(BuildContext context, AppState app, Tone t) => ListView(padding: const EdgeInsets.fromLTRB(gutter, 26, gutter, 8), children: [
    _heading(app.t('onbWidgets'), t),
    const SizedBox(height: 10),
    Text(app.t('onbWidgetsNote'), style: sans(16.5, color: t.sub, height: 1.55)),
  ]);

  Widget _days(BuildContext context, AppState app, Tone t) => ListView(padding: const EdgeInsets.only(top: 26, bottom: 8), children: [
    Padding(padding: const EdgeInsets.symmetric(horizontal: gutter), child: _heading(app.t('chooseDays'), t)),
    Padding(padding: const EdgeInsets.fromLTRB(gutter, 6, gutter, 8), child: Text('${app.t('showNote')} ${app.t('chooseDaysNote')}', style: sans(14.5, color: t.sub, height: 1.45))),
    for (final l in const ['orthodox', 'islamic', 'national', 'cultural']) LayerToggle(l),
  ]);
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.code, required this.selected, required this.onTap});
  final String code;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = context.tone, fill = t.monthFill(1), fg = selected ? onColor(fill) : t.text;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? fill : t.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: selected ? fill : t.line, width: 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(children: [
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(languageNames[code]!, style: serif(19, color: fg, height: 1.3)))),
                const SizedBox(width: 6),
                Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, size: 20, color: selected ? fg : t.off),
              ]),
              const SizedBox(height: 2),
              Text(translate(code, 'welcome'), style: sans(13, w: 500, color: selected ? fg : t.sub, height: 1.35)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count, index;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          margin: const EdgeInsets.symmetric(horizontal: 3.5),
          width: i == index ? 26 : 8,
          height: 8,
          decoration: BoxDecoration(color: i == index ? context.tone.monthFill(1) : context.tone.off, borderRadius: BorderRadius.circular(4)),
        ),
    ]),
  );
}
