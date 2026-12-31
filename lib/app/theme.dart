import 'package:flutter/material.dart';

import '../core/calendar/calendar_data.dart';

const ink = Color(0xFF1F1612);

/// Colours beyond Material's scheme. Every month brings its own [monthFill].
@immutable
class Tone extends ThemeExtension<Tone> {
  const Tone({required this.bg, required this.surface, required this.text, required this.sub, required this.line, required this.off, required this.dark});
  final Color bg, surface, text, sub, line, off;
  final bool dark;

  // Raw cotton and roasted coffee.
  static const light = Tone(bg: Color(0xFFF6F6F3), surface: Color(0xFFFFFFFF), text: ink, sub: Color(0xFF6B5F57), line: Color(0xFFE2DFD9), off: Color(0xFFD5D0C9), dark: false);
  static const night = Tone(bg: Color(0xFF17110E), surface: Color(0xFF231B17), text: Color(0xFFF7EFE6), sub: Color(0xFFB3A497), line: Color(0xFF382C25), off: Color(0xFF4A3C33), dark: true);

  Color monthFill(int month) => CalendarData.instance.monthColors[month - 1];

  /// The month colour, adjusted until it reads as text on this background.
  Color monthInk(int month) => readable(monthFill(month), bg);

  @override
  Tone copyWith() => this;
  @override
  Tone lerp(Tone? other, double t) => other == null || t < 0.5 ? this : other;
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

Color readable(Color c, Color on, [double target = 4.5]) {
  final toward = on.computeLuminance() > 0.4 ? ink : Colors.white;
  var out = c;
  for (var i = 0; i < 20 && contrast(out, on) < target; i++) {
    out = Color.lerp(out, toward, 0.08)!;
  }
  return out;
}

/// Ink or white, whichever reads better on [c]. Matches onColor in Renderer.kt.
Color onColor(Color c) => c.computeLuminance() > 0.3 ? ink : Colors.white;

FontWeight _weight(double w) => FontWeight.values[(w / 100).round().clamp(1, 9) - 1];

/// Roboto Flex, with Noto Sans Ethiopic for Ge'ez script.
TextStyle sans(double size, {double w = 450, double width = 100, Color? color, double? height}) => TextStyle(
  fontFamily: 'Flex',
  fontFamilyFallback: const ['EthiopicSans'],
  fontSize: size,
  fontWeight: _weight(w),
  fontVariations: [FontVariation('wght', w), FontVariation('wdth', width)],
  color: color,
  height: height,
);

/// Noto Serif Ethiopic for names. Latin letters fall through to wide Flex.
TextStyle serif(double size, {double w = 700, Color? color, double? height}) => TextStyle(
  fontFamily: 'EthiopicSerif',
  fontFamilyFallback: const ['Flex'],
  fontSize: size,
  fontWeight: _weight(w),
  fontVariations: [FontVariation('wght', w), const FontVariation('wdth', 112)],
  color: color,
  height: height,
);

ThemeData buildTheme(Tone tone, int month) {
  // [accent] is dark enough to read as text; [fill] is the bright one for shapes.
  final accent = tone.monthInk(month), fill = tone.monthFill(month), onFill = onColor(fill);
  final scheme = ColorScheme.fromSeed(seedColor: tone.monthFill(month), brightness: tone.dark ? Brightness.dark : Brightness.light).copyWith(
    primary: accent,
    onPrimary: onColor(accent),
    surface: tone.bg,
    onSurface: tone.text,
    onSurfaceVariant: tone.sub,
    outlineVariant: tone.line,
    surfaceContainerLow: tone.surface,
    surfaceContainer: tone.surface,
    surfaceContainerHigh: tone.surface,
    surfaceContainerHighest: tone.line,
  );
  final text = TextTheme(
    bodyLarge: sans(16), bodyMedium: sans(15), bodySmall: sans(13),
    titleLarge: serif(22), titleMedium: sans(16, w: 600), titleSmall: sans(14, w: 600),
    labelLarge: sans(15, w: 650), labelMedium: sans(12.5, w: 600), labelSmall: sans(12),
  ).apply(bodyColor: tone.text, displayColor: tone.text);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: tone.bg,
    canvasColor: tone.bg,
    textTheme: text,
    extensions: [tone],
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: tone.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(backgroundColor: tone.bg, surfaceTintColor: Colors.transparent, foregroundColor: tone.text, titleTextStyle: serif(20, color: tone.text), centerTitle: false),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: fill, foregroundColor: onFill, disabledBackgroundColor: tone.line, disabledForegroundColor: tone.sub,
      minimumSize: const Size(64, 52), textStyle: sans(16, w: 650), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: fill, foregroundColor: onFill),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(64, 48), foregroundColor: tone.text, side: BorderSide(color: tone.line, width: 1.5), textStyle: sans(15, w: 600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: accent, textStyle: sans(15, w: 650))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: tone.surface, hintStyle: sans(16, color: tone.sub.withValues(alpha: 0.7)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: tone.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent, width: 2))),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: tone.bg, surfaceTintColor: Colors.transparent, showDragHandle: true, dragHandleColor: tone.off,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: tone.text, contentTextStyle: sans(15, color: tone.bg), actionTextColor: readable(tone.monthFill(month), tone.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: tone.surface, surfaceTintColor: Colors.transparent, height: 68, indicatorColor: tone.monthFill(month),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(size: 24, color: s.contains(WidgetState.selected) ? onColor(tone.monthFill(month)) : tone.sub)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => sans(12, w: s.contains(WidgetState.selected) ? 700 : 500, color: s.contains(WidgetState.selected) ? tone.text : tone.sub))),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: tone.surface, indicatorColor: fill, useIndicator: true, labelType: NavigationRailLabelType.all, groupAlignment: 0, minWidth: 88,
      selectedIconTheme: IconThemeData(size: 24, color: onFill), unselectedIconTheme: IconThemeData(size: 24, color: tone.sub),
      selectedLabelTextStyle: sans(12, w: 700, color: tone.text), unselectedLabelTextStyle: sans(12, w: 500, color: tone.sub)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onFill : tone.sub),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? fill : tone.line),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent)),
  );
}

extension ToneX on BuildContext {
  /// Room for two panes: an unfolded foldable, a tablet or a phone on its side.
  bool get wide => MediaQuery.sizeOf(this).width >= 700;
  Tone get tone => Theme.of(this).extension<Tone>()!;
  Color get accent => Theme.of(this).colorScheme.primary;
}
