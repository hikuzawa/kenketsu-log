import 'package:flutter/material.dart';

import '../services/impact_calculator.dart';
import '../theme/app_theme.dart';

/// Crisp human-silhouette dot grid visualizing estimated patients supported
/// by donation type (400mL / 200mL / Plasma / Platelet) + remaining dots to goal.
class HumanDotGrid extends StatelessWidget {
  const HumanDotGrid({
    super.key,
    required this.impact,
    this.columns = 10,
    this.maxSlots = 50,
    this.dotSize = 24,
  });

  final ImpactSummary impact;
  final int columns;
  final int maxSlots;
  final double dotSize;

  List<Color> _buildSlotColors() {
    final target = impact.peopleGoalTarget;
    final slots = target <= maxSlots ? target : maxSlots;
    final scale = target <= maxSlots ? 1.0 : maxSlots / target;

    int scaled(int count) => (count * scale).round();

    final n400 = scaled(impact.peopleWhole400);
    final n200 = scaled(impact.peopleWhole200);
    final nPlasma = scaled(impact.peoplePlasma);
    final nPlatelet = scaled(impact.peoplePlatelet);

    final list = <Color>[];
    void addColors(Color c, int n) {
      for (var i = 0; i < n && list.length < slots; i++) {
        list.add(c);
      }
    }

    addColors(AppColors.primary, n400);
    addColors(AppColors.coral, n200);
    addColors(AppColors.plasma, nPlasma);
    addColors(AppColors.platelet, nPlatelet);

    while (list.length < slots) {
      list.add(AppColors.dotInactive);
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final slotColors = _buildSlotColors();
    final rows = (slotColors.length / columns).ceil();
    final rowHeight = dotSize * 1.28;
    final totalHeight = rows * rowHeight + (rows - 1) * 6;

    return SizedBox(
      width: double.infinity,
      height: totalHeight,
      child: CustomPaint(
        painter: _HumanDotGridPainter(
          colors: slotColors,
          columns: columns,
          dotSize: dotSize,
        ),
      ),
    );
  }
}

class _HumanDotGridPainter extends CustomPainter {
  const _HumanDotGridPainter({
    required this.colors,
    required this.columns,
    required this.dotSize,
  });

  final List<Color> colors;
  final int columns;
  final double dotSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.isEmpty || columns <= 0) return;
    final cellW = size.width / columns;
    final rows = (colors.length / columns).ceil();
    final cellH = size.height / rows;

    for (var i = 0; i < colors.length; i++) {
      final r = i ~/ columns;
      final c = i % columns;
      final cx = cellW * (c + 0.5);
      final cy = cellH * (r + 0.5);
      final s = dotSize;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.fill;

      // Head
      final headR = s * 0.19;
      canvas.drawCircle(Offset(cx, cy - s * 0.27), headR, paint);

      // Shoulders / torso
      final bodyRect = RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(cx, cy + s * 0.18),
          width: s * 0.60,
          height: s * 0.50,
        ),
        topLeft: Radius.circular(s * 0.28),
        topRight: Radius.circular(s * 0.28),
        bottomLeft: Radius.circular(s * 0.10),
        bottomRight: Radius.circular(s * 0.10),
      );
      canvas.drawRRect(bodyRect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HumanDotGridPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.columns != columns ||
      oldDelegate.dotSize != dotSize;
}
