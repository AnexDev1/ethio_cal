// Paints the onboarding landscape at banner sizes for the brand kit.
//   flutter test tool/render_scenes_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zare/ui/journey.dart';

void main() {
  testWidgets('scenes', (tester) async {
    final out = Directory('brand/source/scenes')..createSync(recursive: true);
    late ui.Image flower;
    await tester.runAsync(() async => flower = await decodeImageFromList(File('assets/icon/flower.png').readAsBytesSync()));
    for (final (name, page, w, h, sunX) in const [
      ('feature', 0.0, 1024.0, 500.0, 0.64), ('wide', 0.0, 1640.0, 547.0, 0.64), ('strip', 0.0, 1584.0, 396.0, 0.64),
      ('promo', 0.0, 1920.0, 1080.0, 0.27), ('square_sunrise', 0.0, 1080.0, 1080.0, 0.5), ('square_day', 1.0, 1080.0, 1080.0, 0.5), ('square_evening', 2.0, 1080.0, 1080.0, 0.5),
      ('story_sunrise', 0.0, 1080.0, 1920.0, 0.5), ('story_evening', 2.0, 1080.0, 1920.0, 0.5),
    ]) {
      // Half size at double density keeps birds, straw and stars in proportion.
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(w / 2, h / 2);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: CustomPaint(size: Size(w / 2, h / 2), painter: JourneyPainter(page: page, rise: 1, time: 0.2, flower: flower, sunX: sunX))));
      await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
        File('${out.path}/$name.png').writeAsBytesSync((await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      });
    }
    tester.view.reset();
  });
}
