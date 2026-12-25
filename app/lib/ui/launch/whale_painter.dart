// The Android derivative keeps the launch timeline but uses the installed
// project's icon and label. Upstream mascot artwork is not distributed.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../state/app_info.dart';

enum WhaleColours { light, dark }

class WhaleScene {
  WhaleScene({required this.dark, this.icon, TextStyle? text})
    : label = TextPainter(
        text: TextSpan(
          text: AppInfo.name,
          style: (text ?? const TextStyle()).copyWith(
            color: dark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      );

  final bool dark;
  final ui.Image? icon;
  final TextPainter label;
  WhaleColours get colours => dark ? WhaleColours.dark : WhaleColours.light;

  void dispose() => label.dispose();
}

class WhalePainter extends CustomPainter {
  WhalePainter({required this.scene, required this.cover, required this.progress}) : super(repaint: progress);

  final WhaleScene scene;
  final Rect cover;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final icon = scene.icon;
    if (icon != null) {
      paintImage(canvas: canvas, rect: cover, image: icon, fit: BoxFit.contain);
    }
    final t = Curves.easeOut.transform(progress.value);
    final text = scene.label..layout(maxWidth: size.width * .9);
    final y = icon == null ? cover.center.dy - text.height / 2 : cover.bottom + 12;
    text.paint(canvas, Offset((size.width - text.width) / 2, y + 8 * (1 - t)));
  }

  @override
  bool shouldRepaint(WhalePainter old) => old.scene != scene || old.cover != cover || old.progress != progress;
}
