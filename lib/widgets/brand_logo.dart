import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Custom droplet-with-heart brand emblem (strictly NO Red Cross symbol).
class DropletHeartLogo extends StatelessWidget {
  const DropletHeartLogo({
    super.key,
    this.size = 28,
    this.color = AppColors.primary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DropletHeartPainter(color)),
    );
  }
}

class _DropletHeartPainter extends CustomPainter {
  const _DropletHeartPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final dropPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final drop = Path()
      ..moveTo(w * 0.5, h * 0.08)
      ..cubicTo(w * 0.5, h * 0.08, w * 0.16, h * 0.45, w * 0.16, h * 0.64)
      ..arcToPoint(
        Offset(w * 0.84, h * 0.64),
        radius: Radius.circular(w * 0.34),
        clockwise: false,
      )
      ..cubicTo(w * 0.84, h * 0.45, w * 0.5, h * 0.08, w * 0.5, h * 0.08)
      ..close();

    canvas.drawPath(drop, dropPaint);

    // Subtle warm white heart inside droplet
    final heartPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final hx = w * 0.5;
    final hy = h * 0.62;
    final hs = w * 0.16;
    final heart = Path()
      ..moveTo(hx, hy + hs * 0.95)
      ..cubicTo(
        hx - hs * 1.45,
        hy + hs * 0.15,
        hx - hs * 1.25,
        hy - hs * 0.95,
        hx,
        hy - hs * 0.25,
      )
      ..cubicTo(
        hx + hs * 1.25,
        hy - hs * 0.95,
        hx + hs * 1.45,
        hy + hs * 0.15,
        hx,
        hy + hs * 0.95,
      )
      ..close();

    canvas.drawPath(heart, heartPaint);
  }

  @override
  bool shouldRepaint(covariant _DropletHeartPainter oldDelegate) =>
      oldDelegate.color != color;
}
