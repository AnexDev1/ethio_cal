import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/calendar/calendar_data.dart';

/// Draws a month's woven band (tibeb) from the pattern in calendar.json,
/// one square per thread crossing.
void paintTibeb(Canvas canvas, Rect rect, int month, Color main, Color tint, Color dark, {int rows = 9}) {
  final q = CalendarData.instance.tibeb[month - 1];
  final cell = rect.height / rows;
  final paint = Paint()..isAntiAlias = false;
  final cols = (rect.width / cell).ceil();
  for (var c = 0; c < cols; c++) {
    var cc = c % 12;
    if (cc > 6) cc = 12 - cc;
    for (var r = 0; r < rows; r++) {
      var rr = r % 8;
      if (rr > 4) rr = 8 - rr;
      final ch = q[rr][cc];
      if (ch == '.') continue;
      paint.color = switch (ch) { '1' => main, '2' => tint, _ => dark };
      final x = rect.left + c * cell;
      canvas.drawRect(Rect.fromLTRB(x, rect.top + r * cell, math.min(x + cell, rect.right), rect.top + (r + 1) * cell), paint);
    }
  }
}

class TibebBand extends StatelessWidget {
  const TibebBand({super.key, required this.month, this.height = 18, this.on});
  final int month;
  final double height;

  /// Set when the band sits on a coloured surface instead of the page.
  final Color? on;
  @override
  Widget build(BuildContext context) {
    final t = context.tone, fill = t.monthFill(month);
    final fg = on == null ? null : onColor(on!);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _TibebPainter(
            month,
            fg ?? fill,
            fg == null ? Color.lerp(fill, t.bg, 0.5)! : Color.lerp(on, fg, 0.45)!,
            fg == null ? t.text : Color.lerp(on, fg, 0.75)!,
          ),
        ),
      ),
    );
  }
}

class _TibebPainter extends CustomPainter {
  _TibebPainter(this.month, this.main, this.tint, this.dark);
  final int month;
  final Color main, tint, dark;
  @override
  void paint(Canvas canvas, Size size) => paintTibeb(canvas, Offset.zero & size, month, main, tint, dark);
  @override
  bool shouldRepaint(_TibebPainter o) => o.month != month || o.main != main || o.dark != dark || o.tint != tint;
}

/// The two-row dot meter from the original widgets.
class DotMeter extends StatelessWidget {
  const DotMeter({super.key, required this.value, this.columns = 20, this.color, this.off});

  /// 0 to 1.
  final double value;
  final int columns;
  final Color? color, off;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: value),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => SizedBox(
      height: 16,
      width: double.infinity,
      child: CustomPaint(painter: _MeterPainter(v, columns, color ?? context.tone.text, off ?? context.tone.off)),
    ),
  );
}

class _MeterPainter extends CustomPainter {
  _MeterPainter(this.value, this.columns, this.on, this.off);
  final double value;
  final int columns;
  final Color on, off;
  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / columns, r = math.min(step * 0.25, size.height * 0.17);
    final filled = value >= 1 ? columns * 2 : (value * columns * 2).floor();
    final p = Paint();
    for (var i = 0; i < columns * 2; i++) {
      p.color = i < filled ? on : off;
      canvas.drawCircle(Offset(step * (i ~/ 2) + r, i.isEven ? size.height * 0.24 : size.height * 0.76), r, p);
    }
  }

  @override
  bool shouldRepaint(_MeterPainter o) => o.value != value || o.on != on || o.off != off;
}

/// One dot per day of a run of days, such as a fasting season.
class DayDots extends StatelessWidget {
  const DayDots({super.key, required this.total, required this.done, required this.color});
  final int total, done;
  final Color color;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
    const pitch = 13.0;
    final perRow = math.max(1, c.maxWidth ~/ pitch);
    return SizedBox(
      width: c.maxWidth,
      height: (total / perRow).ceil() * pitch,
      child: CustomPaint(painter: _DayDotsPainter(total, done, perRow, pitch, color, context.tone.off)),
    );
  });
}

class _DayDotsPainter extends CustomPainter {
  _DayDotsPainter(this.total, this.done, this.perRow, this.pitch, this.on, this.off);
  final int total, done, perRow;
  final double pitch;
  final Color on, off;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < total; i++) {
      canvas.drawCircle(Offset(pitch * (i % perRow) + 5, pitch * (i ~/ perRow) + pitch / 2), i == done - 1 ? 5 : 3.6, Paint()..color = i < done ? on : off);
    }
  }

  @override
  bool shouldRepaint(_DayDotsPainter o) => o.done != done || o.total != total || o.on != on || o.perRow != perRow;
}

/// The Ethiopian day as a ring of dots. It starts at sunrise on the left,
/// crosses the top at noon, and spends the night underneath.
class DayRing extends StatelessWidget {
  const DayRing({super.key, required this.minutes, this.size = 128});

  /// Minutes past midnight.
  final int minutes;
  final double size;
  @override
  Widget build(BuildContext context) {
    final t = context.tone;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _RingPainter(minutes, context.accent, t.off, t.text, t.bg)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.minutes, this.accent, this.off, this.text, this.bg);
  final int minutes;
  final Color accent, off, text, bg;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), radius = size.width / 2 - 9;
    final since = (minutes - 360) % 1440;
    Offset at(double m, [double r = 0]) {
      final a = math.pi + m / 1440 * 2 * math.pi;
      return c + Offset(math.cos(a), math.sin(a)) * (radius - r);
    }

    for (var i = 0; i < 48; i++) {
      final m = i * 30.0, hour = i % 12 == 0;
      canvas.drawCircle(at(m), hour ? 3.4 : 2.3, Paint()..color = m <= since ? accent : off);
    }
    // Horizon between day and night.
    canvas.drawLine(at(0, 14), at(720, 14), Paint()..color = off..strokeWidth = 1.5);
    final day = since < 720, pos = at(since.toDouble());
    canvas.drawCircle(pos, 11, Paint()..color = bg);
    canvas.drawCircle(pos, 8, Paint()..color = accent);
    // A bite out of the disc turns the sun into a moon.
    if (!day) canvas.drawCircle(pos + const Offset(3.5, -2.5), 6, Paint()..color = bg);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.minutes != minutes || o.accent != accent || o.off != off;
}

/// The adey flower: twelve full petals and one small one, for the twelve
/// months of thirty days and the five or six days of Pagume.
class FlowerGeometry {
  FlowerGeometry(this.center, this.radius);
  final Offset center;
  final double radius;

  static const _small = 0.5; // Pagume's share of a full petal's angle
  static const _unit = 2 * math.pi / (12 + _small);

  /// Middle angle of a petal; Meskerem starts just right of the top.
  static double angle(int month) => -math.pi / 2 + _unit * (month == 13 ? 12 + _small / 2 - 0.0 : month - 0.5);

  Path petal(int month) {
    final small = month == 13;
    final len = radius * (small ? 0.56 : 1.0), inner = radius * 0.27;
    final half = math.tan(_unit * (small ? _small : 1) / 2) * 0.92;
    final a = angle(month), dir = Offset(math.cos(a), math.sin(a)), n = Offset(-dir.dy, dir.dx);
    Offset p(double along, double side) => center + dir * along + n * side;
    final wide = len * 0.72 * half, tip = len;
    return Path()
      ..moveTo(p(inner, 0).dx, p(inner, 0).dy)
      ..cubicTo(p(len * 0.42, wide * 0.72).dx, p(len * 0.42, wide * 0.72).dy, p(len * 0.62, wide * 1.32).dx, p(len * 0.62, wide * 1.32).dy, p(len * 0.86, wide * 1.12).dx, p(len * 0.86, wide * 1.12).dy)
      ..cubicTo(p(len * 0.98, wide).dx, p(len * 0.98, wide).dy, p(tip, wide * 0.45).dx, p(tip, wide * 0.45).dy, p(tip, 0).dx, p(tip, 0).dy)
      ..cubicTo(p(tip, -wide * 0.45).dx, p(tip, -wide * 0.45).dy, p(len * 0.98, -wide).dx, p(len * 0.98, -wide).dy, p(len * 0.86, -wide * 1.12).dx, p(len * 0.86, -wide * 1.12).dy)
      ..cubicTo(p(len * 0.62, -wide * 1.32).dx, p(len * 0.62, -wide * 1.32).dy, p(len * 0.42, -wide * 0.72).dx, p(len * 0.42, -wide * 0.72).dy, p(inner, 0).dx, p(inner, 0).dy)
      ..close();
  }

  /// Month under [pos], or null for the centre and outside.
  int? hit(Offset pos) {
    final v = pos - center;
    if (v.distance < radius * 0.24 || v.distance > radius * 1.08) return null;
    final turn = (math.atan2(v.dy, v.dx) + math.pi / 2) % (2 * math.pi);
    return (turn / _unit).floor().clamp(0, 12) + 1;
  }
}

class FlowerPainter extends CustomPainter {
  FlowerPainter({required this.colors, required this.heart, this.highlight, this.ring});
  final List<Color> colors;
  final Color heart;
  final int? highlight;
  final Color? ring;
  @override
  void paint(Canvas canvas, Size size) {
    final g = FlowerGeometry(size.center(Offset.zero), size.shortestSide / 2 * 0.96);
    for (var m = 1; m <= 13; m++) {
      canvas.drawPath(g.petal(m), Paint()..color = colors[m - 1]);
      if (m == highlight && ring != null) {
        canvas.drawPath(g.petal(m), Paint()..color = ring!..style = PaintingStyle.stroke..strokeWidth = 3..strokeJoin = StrokeJoin.round);
      }
    }
    canvas.drawCircle(g.center, g.radius * 0.2, Paint()..color = heart);
  }

  @override
  bool shouldRepaint(FlowerPainter o) => o.highlight != highlight || o.heart != heart || o.colors.first != colors.first || o.colors.last != colors.last;
}
