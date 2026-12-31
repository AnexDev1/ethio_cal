import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A day in the Ethiopian highlands, seen from sunrise ([page] 0) through
/// midday (1) to coffee under the stars (2). Everything in between blends.
class JourneyPainter extends CustomPainter {
  JourneyPainter({required this.page, required this.rise, required this.time, required this.flower, this.sunX = 0.5});

  /// Which part of the day, 0 to 2.
  final double page;

  /// How far the first sunrise has come, 0 to 1.
  final double rise;

  /// A loop from 0 to 1 that moves steam, birds and stars.
  final double time;
  final ui.Image? flower;

  /// Where the sun rises, from left to right.
  final double sunX;

  static const _sky = [
    [Color(0xFF5B1238), Color(0xFFC23A3F), Color(0xFFFFA14F)],
    [Color(0xFF2B79B8), Color(0xFF79BBDD), Color(0xFFFFE7B5)],
    [Color(0xFF140B2E), Color(0xFF43205A), Color(0xFFCF5B43)],
  ];
  static const _land = [
    [Color(0xFFB5404A), Color(0xFF7E1D3A), Color(0xFF4A102C), Color(0xFF2A0A1C)],
    [Color(0xFF8DB98A), Color(0xFF4C9462), Color(0xFF23694B), Color(0xFF123F34)],
    [Color(0xFF6B3462), Color(0xFF452152), Color(0xFF2A1440), Color(0xFF150A24)],
  ];

  Color _mix(List<List<Color>> of, int i) => page <= 1 ? Color.lerp(of[0][i], of[1][i], page.clamp(0, 1))! : Color.lerp(of[1][i], of[2][i], (page - 1).clamp(0, 1))!;

  double get _evening => (page - 1).clamp(0.0, 1.0);

  /// How present something is that belongs to page [i].
  double _near(int i) => (1 - (page - i).abs()).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, u = math.min(w, h);
    canvas.clipRect(Offset.zero & s);
    canvas.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * 0.8), [for (var i = 0; i < 3; i++) _mix(_sky, i)], const [0, 0.55, 1]));
    _stars(canvas, s);
    _sun(canvas, s, u);
    _moon(canvas, s, u);
    _birds(canvas, s, u);

    final far = _mix(_land, 0), mid = _mix(_land, 1), close = _mix(_land, 2), front = _mix(_land, 3);
    _ridge(canvas, s, (x) => h * 0.71 - _amba(x / u * 3.4 + page * 0.9 + 4.1) * h * 0.115, far, 0.55);
    double hill(double x) => h * 0.76 + h * 0.045 * math.sin(x / u * 3.0 + page * 1.6 + 0.5) + h * 0.018 * math.sin(x / u * 6.1 + page * 2.2);
    _ridge(canvas, s, hill, mid, 0.8);
    // The village and its trees slide past more quickly than the hills behind.
    final shift = -page * w * 0.75;
    for (final (at, size) in const [(0.74, 0.115), (0.875, 0.15), (1.62, 0.12), (1.5, 0.09)]) {
      final x = at * w + shift;
      if (x > -u * 0.3 && x < w + u * 0.3) _tukul(canvas, Offset(x, hill(x) + h * 0.022), u * size, close, front);
    }
    for (final (at, size) in const [(0.13, 0.27), (0.31, 0.15), (1.24, 0.3), (2.35, 0.24)]) {
      final x = at * w + shift;
      if (x > -u * 0.3 && x < w + u * 0.3) _acacia(canvas, Offset(x, hill(x) + h * 0.03), u * size, front);
    }
    double lap(double x) => h * 0.87 + h * 0.035 * math.sin(x / u * 2.4 + page * 2.6 + 2.2);
    _ridge(canvas, s, lap, front, 1);
    if (page > 1) _coffee(canvas, Offset(w * (0.5 + (2 - page) * 1.1), h * 0.835), math.min(h * 0.115, w * 0.13));
  }

  /// Flat-topped mountains, like the Simien's.
  double _amba(double x) {
    final a = math.sin(x) + 0.45 * math.sin(x * 2.3 + 1.1);
    return 1 / (1 + math.exp(-a * 6)) + 0.10 * math.sin(x * 1.3) + 0.03 * math.sin(x * 9);
  }

  void _ridge(Canvas canvas, Size s, double Function(double) y, Color c, double depth) {
    final p = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width + 4; x += 4) {
      p.lineTo(x, y(x));
    }
    p
      ..lineTo(s.width + 4, s.height)
      ..close();
    final top = p.getBounds().top;
    canvas.drawPath(p, Paint()..shader = ui.Gradient.linear(Offset(0, top), Offset(0, s.height), [Color.lerp(c, Colors.white, 0.10 * depth)!, Color.lerp(c, Colors.black, 0.12)!]));
  }

  void _sun(Canvas canvas, Size s, double u) {
    final up = Curves.easeOutCubic.transform(rise);
    final a = Offset(s.width * sunX, s.height * (0.665 + 0.36 * (1 - up))), b = Offset(s.width * 0.83, s.height * 0.2), c = Offset(s.width * 0.05, s.height * 0.95);
    final at = page <= 1 ? Offset.lerp(a, b, page)! + Offset(0, -math.sin(page * math.pi) * s.height * 0.08) : Offset.lerp(b, c, page - 1)!;
    final r = page <= 1 ? ui.lerpDouble(u * 0.42, u * 0.15, page)! : ui.lerpDouble(u * 0.15, u * 0.2, page - 1)!;
    final glow = Color.lerp(const Color(0xFFFFC46B), const Color(0xFFFF8A4C), _evening)!;
    canvas.drawCircle(at, r * 2.3, Paint()..shader = ui.Gradient.radial(at, r * 2.3, [glow.withValues(alpha: 0.6 * up), glow.withValues(alpha: 0)]));
    if (flower == null) return;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate((1 - up) * -0.8 + page * 2 * math.pi / 13 * 3);
    final k = r * (0.72 + 0.28 * up);
    canvas.drawImageRect(flower!, Rect.fromLTWH(0, 0, flower!.width.toDouble(), flower!.height.toDouble()), Rect.fromCircle(center: Offset.zero, radius: k), Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  }

  void _stars(Canvas canvas, Size s) {
    if (_evening == 0) return;
    final rnd = math.Random(13);
    for (var i = 0; i < 46; i++) {
      final at = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height * 0.5), big = i < 13;
      final blink = 0.65 + 0.35 * math.sin((time * (1 + i % 3) + rnd.nextDouble()) * 2 * math.pi);
      canvas.drawCircle(at, big ? 1.7 : 0.9, Paint()..color = const Color(0xFFFFF1D0).withValues(alpha: _evening * blink * (big ? 0.95 : 0.6)));
    }
  }

  void _moon(Canvas canvas, Size s, double u) {
    if (_evening == 0) return;
    final at = Offset(s.width * 0.79, s.height * (0.5 - 0.27 * Curves.easeOut.transform(_evening))), r = u * 0.078;
    canvas.drawCircle(at, r * 3, Paint()..shader = ui.Gradient.radial(at, r * 3, [const Color(0xFFFFE9B0).withValues(alpha: 0.28 * _evening), const Color(0x00FFE9B0)]));
    final moon = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: at, radius: r)), Path()..addOval(Rect.fromCircle(center: at + Offset(-r * 0.46, -r * 0.2), radius: r * 0.86)));
    canvas.drawPath(moon, Paint()..color = const Color(0xFFFFEFC4).withValues(alpha: _evening));
  }

  void _birds(Canvas canvas, Size s, double u) {
    final show = math.max(_near(0) * rise, _near(1) * 0.8);
    if (show == 0) return;
    final paint = Paint()
      ..color = _mix(_land, 3).withValues(alpha: 0.75 * show)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = u * 0.006;
    for (final (i, x, y, k) in const [(0, 0.16, 0.40, 1.0), (1, 0.225, 0.365, 0.75), (2, 0.10, 0.355, 0.65)]) {
      final flap = math.sin((time * 8 + i * 0.3) * 2 * math.pi) * 0.35 + 0.65, z = u * 0.03 * k;
      final at = Offset(s.width * (x + time * 0.05 - page * 0.1 + (sunX - 0.5) * 5), s.height * (y + math.sin(time * 2 * math.pi + i) * 0.006));
      canvas.drawPath(Path()
        ..moveTo(at.dx - z, at.dy - z * 0.5 * flap)
        ..quadraticBezierTo(at.dx - z * 0.4, at.dy - z * 0.7 * flap, at.dx, at.dy)
        ..quadraticBezierTo(at.dx + z * 0.4, at.dy - z * 0.7 * flap, at.dx + z, at.dy - z * 0.5 * flap), paint);
    }
  }

  /// A round house with a thatched roof; [z] is the width of the wall.
  void _tukul(Canvas canvas, Offset at, double z, Color wall, Color dark) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    final lit = Color.lerp(wall, const Color(0xFFFFC27A), 0.28)!;
    final body = Path()
      ..moveTo(-z * 0.5, -z * 0.55)
      ..lineTo(-z * 0.5, 0)
      ..quadraticBezierTo(0, z * 0.12, z * 0.5, 0)
      ..lineTo(z * 0.5, -z * 0.55)
      ..close();
    canvas.drawPath(body, Paint()..shader = ui.Gradient.linear(Offset(-z * 0.5, 0), Offset(z * 0.5, 0), [lit, wall, dark], const [0, 0.55, 1]));
    canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(-z * 0.1, -z * 0.4, z * 0.12, z * 0.055), topLeft: Radius.circular(z * 0.11), topRight: Radius.circular(z * 0.11)), Paint()..color = Color.lerp(dark, const Color(0xFFFFC04A), _evening * 0.95)!);
    final roof = Path()
      ..moveTo(0, -z * 1.28)
      ..quadraticBezierTo(-z * 0.28, -z * 0.8, -z * 0.72, -z * 0.46)
      ..quadraticBezierTo(0, -z * 0.27, z * 0.72, -z * 0.46)
      ..quadraticBezierTo(z * 0.28, -z * 0.8, 0, -z * 1.28)
      ..close();
    canvas.drawPath(roof, Paint()..shader = ui.Gradient.linear(Offset(-z * 0.7, 0), Offset(z * 0.7, 0), [Color.lerp(lit, const Color(0xFFFFB13C), 0.4)!, Color.lerp(wall, dark, 0.4)!, dark], const [0, 0.5, 1]));
    final straw = Paint()
      ..color = dark.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = z * 0.018;
    for (final k in const [-0.42, -0.2, 0.02, 0.24]) {
      canvas.drawPath(Path()
        ..moveTo(k * z * 0.1, -z * 1.18)
        ..quadraticBezierTo(k * z * 0.5, -z * 0.8, k * z * 1.15, -z * 0.4), straw);
    }
    canvas.drawCircle(Offset(0, -z * 1.3), z * 0.05, Paint()..color = dark);
    canvas.restore();
  }

  /// An umbrella acacia; [z] is its height.
  void _acacia(Canvas canvas, Offset at, double z, Color c) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    final wood = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void limb(double x0, double y0, double x1, double y1, double x2, double y2, double t) => canvas.drawPath(Path()
      ..moveTo(x0 * z, y0 * z)
      ..quadraticBezierTo(x1 * z, y1 * z, x2 * z, y2 * z), wood..strokeWidth = t * z);
    limb(0, 0.05, 0.03, -0.25, -0.01, -0.48, 0.065);
    limb(-0.01, -0.42, -0.08, -0.62, -0.3, -0.76, 0.036);
    limb(-0.01, -0.44, 0.07, -0.62, 0.27, -0.8, 0.036);
    limb(0, -0.46, 0.01, -0.62, -0.03, -0.84, 0.03);
    for (final (x, y, a, b, light) in const [(-0.27, -0.79, 0.27, 0.075, 0.0), (0.26, -0.83, 0.29, 0.08, 0.0), (-0.02, -0.91, 0.36, 0.09, 0.07)]) {
      final box = Rect.fromCenter(center: Offset(x * z, y * z), width: a * z * 2, height: b * z * 2);
      canvas.drawPath(Path()
        ..moveTo(box.left, box.bottom - box.height * 0.3)
        ..cubicTo(box.left + box.width * 0.1, box.top, box.right - box.width * 0.1, box.top, box.right, box.bottom - box.height * 0.3)
        ..quadraticBezierTo(box.center.dx, box.bottom + box.height * 0.18, box.left, box.bottom - box.height * 0.3)
        ..close(), Paint()..color = Color.lerp(c, _mix(_land, 1), light * 4)!);
    }
    canvas.restore();
  }

  /// A jebena and three cups on their tray. [z] is the radius of the pot.
  void _coffee(Canvas canvas, Offset at, double z) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    const clay = Color(0xFF7A3524), deep = Color(0xFF2B100D), rim = Color(0xFFE0835A);
    canvas.drawCircle(Offset(0, -z), z * 4.2, Paint()..shader = ui.Gradient.radial(Offset(0, -z), z * 4.2, [const Color(0x66FF9A45), const Color(0x00FF9A45)]));

    // The tray, with a woven band.
    final tray = RRect.fromRectAndRadius(Rect.fromLTRB(-z * 2.9, z * 0.02, z * 2.9, z * 0.62), Radius.circular(z * 0.16));
    for (final x in const [-2.4, 2.4]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x * z - z * 0.14, z * 0.5, z * 0.28, z * 0.42), Radius.circular(z * 0.08)), Paint()..color = deep);
    }
    canvas.drawRRect(tray, Paint()..shader = ui.Gradient.linear(Offset(0, z * 0.02), Offset(0, z * 0.62), const [Color(0xFFC8313A), Color(0xFF8C1C30)]));
    canvas.save();
    canvas.clipRRect(tray);
    for (var i = -7; i <= 7; i++) {
      final c = Offset(i * z * 0.42, z * 0.34);
      void gem(double r, Color k) => canvas.drawPath(Path()
        ..addPolygon([c + Offset(0, -r), c + Offset(r * 0.9, 0), c + Offset(0, r), c + Offset(-r * 0.9, 0)], true), Paint()..color = k);
      gem(z * 0.2, i.isEven ? const Color(0xFFFFC61A) : const Color(0xFF1F8565));
      gem(z * 0.1, const Color(0xFFFFF3DC));
    }
    canvas.restore();
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-z * 3, -z * 0.06, z * 3, z * 0.1), Radius.circular(z * 0.08)), Paint()..color = const Color(0xFFE9574A));

    // The jebena: a round body, a long neck, a spout and a handle.
    final pot = Offset(-z * 0.95, -z * 0.86);
    canvas
      ..save()
      ..translate(pot.dx, pot.dy);
    canvas.drawPath(Path()
      ..moveTo(z * 0.16, -z * 1.72)
      ..cubicTo(z * 1.25, -z * 1.9, z * 1.35, -z * 0.75, z * 0.7, -z * 0.38), Paint()
      ..color = const Color(0xFF4E1F17)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = z * 0.2);
    final body = Path()
      ..moveTo(-z * 0.3, -z * 2.16)
      ..quadraticBezierTo(0, -z * 2.26, z * 0.3, -z * 2.16)
      ..cubicTo(z * 0.12, -z * 1.85, z * 0.16, -z * 1.2, z * 0.34, -z * 0.82)
      ..cubicTo(z * 0.85, -z * 0.66, z * 1.02, -z * 0.28, z * 0.98, z * 0.1)
      ..cubicTo(z * 0.92, z * 0.62, z * 0.5, z * 0.86, 0, z * 0.86)
      ..cubicTo(-z * 0.5, z * 0.86, -z * 0.92, z * 0.62, -z * 0.98, z * 0.1)
      ..cubicTo(-z * 1.02, -z * 0.28, -z * 0.85, -z * 0.66, -z * 0.34, -z * 0.82)
      ..cubicTo(-z * 0.16, -z * 1.2, -z * 0.12, -z * 1.85, -z * 0.3, -z * 2.16)
      ..close();
    canvas.drawPath(Path()
      ..moveTo(-z * 0.6, -z * 0.62)
      ..cubicTo(-z * 0.95, -z * 0.8, -z * 1.05, -z * 1.1, -z * 1.3, -z * 1.34)
      ..lineTo(-z * 1.47, -z * 1.2)
      ..cubicTo(-z * 1.28, -z * 0.8, -z * 1.2, -z * 0.35, -z * 0.86, -z * 0.12)
      ..close(), Paint()..color = const Color(0xFF6A2B1E));
    canvas.drawPath(body, Paint()..shader = ui.Gradient.radial(Offset(-z * 0.35, -z * 0.35), z * 1.7, const [Color(0xFFB4583A), clay, deep], const [0, 0.42, 1]));
    canvas.drawPath(Path()
      ..moveTo(-z * 0.74, z * 0.02)
      ..quadraticBezierTo(-z * 0.72, -z * 0.4, -z * 0.34, -z * 0.56), Paint()
      ..color = rim.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = z * 0.07);
    final band = Paint()
      ..color = const Color(0xFFFFC61A).withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = z * 0.05;
    canvas.drawPath(Path()
      ..moveTo(-z * 0.31, -z * 0.9)
      ..quadraticBezierTo(0, -z * 0.8, z * 0.31, -z * 0.9), band);
    // Its little woven stopper.
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -z * 2.27), width: z * 0.36, height: z * 0.24), Radius.circular(z * 0.1)), Paint()..color = const Color(0xFFFFC61A));
    canvas.drawCircle(Offset(0, -z * 2.44), z * 0.09, Paint()..color = const Color(0xFFC8313A));
    canvas.restore();

    for (final (i, x) in const [(0, 0.75), (1, 1.6), (2, 2.45)]) {
      canvas
        ..save()
        ..translate(x * z, -z * 0.08);
      _steam(canvas, Offset(0, -z * 0.72), z, i);
      canvas.drawOval(Rect.fromCenter(center: Offset(0, 0), width: z * 0.72, height: z * 0.13), Paint()..color = const Color(0xFFE8D8C4));
      final cup = Path()
        ..moveTo(-z * 0.31, -z * 0.56)
        ..cubicTo(-z * 0.3, -z * 0.2, -z * 0.2, -z * 0.06, -z * 0.13, -z * 0.02)
        ..lineTo(z * 0.13, -z * 0.02)
        ..cubicTo(z * 0.2, -z * 0.06, z * 0.3, -z * 0.2, z * 0.31, -z * 0.56)
        ..close();
      canvas.drawPath(cup, Paint()..shader = ui.Gradient.linear(Offset(-z * 0.3, 0), Offset(z * 0.3, 0), const [Color(0xFFFFFBF2), Color(0xFFD9C6B4)]));
      canvas.save();
      canvas.clipPath(cup);
      canvas.drawRect(Rect.fromLTRB(-z, -z * 0.42, z, -z * 0.35), Paint()..color = const Color(0xFF1F8565));
      canvas.drawRect(Rect.fromLTRB(-z, -z * 0.35, z, -z * 0.28), Paint()..color = const Color(0xFFFFC61A));
      canvas.drawRect(Rect.fromLTRB(-z, -z * 0.28, z, -z * 0.21), Paint()..color = const Color(0xFFC8313A));
      canvas.restore();
      canvas.drawOval(Rect.fromCenter(center: Offset(0, -z * 0.56), width: z * 0.62, height: z * 0.15), Paint()..color = const Color(0xFFFFF6E8));
      canvas.drawOval(Rect.fromCenter(center: Offset(0, -z * 0.55), width: z * 0.52, height: z * 0.105), Paint()..color = const Color(0xFF3A1710));
      canvas.restore();
    }
    canvas.restore();
  }

  void _steam(Canvas canvas, Offset from, double z, int i) {
    final p = Path()..moveTo(from.dx, from.dy);
    for (var k = 1; k <= 24; k++) {
      final f = k / 24;
      p.lineTo(from.dx + math.sin(f * 6 - time * 4 * math.pi + i * 1.7) * z * 0.13 * f, from.dy - f * z * 1.25);
    }
    canvas.drawPath(p, Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = z * 0.09
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, z * 0.04)
      ..shader = ui.Gradient.linear(from, from - Offset(0, z * 1.25), const [Color(0x99FFF3E0), Color(0x00FFF3E0)]));
  }

  @override
  bool shouldRepaint(JourneyPainter o) => o.page != page || o.rise != rise || o.time != time || o.flower != flower;
}
