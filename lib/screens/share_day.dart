import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/eth_date.dart';
import '../ui/common.dart';
import '../ui/paint.dart';

/// Turns whatever [key] is painting into a PNG and opens the share sheet.
Future<void> shareBoundary(GlobalKey key, String name) async {
  final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final img = await box.toImage(pixelRatio: 1080 / box.size.width);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(data!.buffer.asUint8List(), mimeType: 'image/png', name: '$name.png')],
    fileNameOverrides: ['$name.png'],
  ));
}

/// Preview sheet for a card of [d], with a share button.
Future<void> shareDay(BuildContext context, EthDate d) {
  final key = GlobalKey();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 1, child: RepaintBoundary(key: key, child: DayCard(d))))),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: () => shareBoundary(key, 'day-${d.year}-${d.month}-${d.day}'),
            icon: const Icon(Icons.ios_share_rounded),
            label: Text(context.app.t('share')))),
        ]),
      ),
    ),
  );
}

class DayCard extends StatelessWidget {
  const DayCard(this.d, {super.key});
  final EthDate d;
  @override
  Widget build(BuildContext context) {
    final app = context.app, fill = context.tone.monthFill(d.month), on = onColor(fill);
    final h = app.almanac.on(d).firstOrNull;
    return FittedBox(
      child: Container(
        width: 360,
        height: 360,
        color: fill,
        child: Column(children: [
          const SizedBox(height: 14),
          TibebBand(month: d.month, height: 27, on: fill),
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(app.weekday(d), style: serif(24, color: on, height: 1.2)),
            FittedBox(child: Text(app.num(d.day), style: app.geez ? serif(124, color: on, height: 1.15) : sans(140, w: 900, width: 112, color: on, height: 1.05).copyWith(letterSpacing: -4))),
            Text('${app.month(d.month)} ${app.num(d.year)}', style: serif(27, color: on, height: 1.3)),
            Text(app.greg(d), style: sans(15, w: 550, color: on, height: 1.5)),
            if (h != null) Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: Text(h.def.name.of(app.lang), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: serif(18, color: on))),
          ])),
          TibebBand(month: d.month, height: 27, on: fill),
          const SizedBox(height: 14),
        ]),
      ),
    );
  }
}
