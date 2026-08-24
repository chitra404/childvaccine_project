// ============================================================================
// FILE: simple_line_chart.dart
// PURPOSE: A small dependency-free line chart (CustomPainter) for the
//          Admin Reports "Monthly Vaccination Trend" visualization.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'responsive_gap.dart';

class SimpleLineChart extends StatelessWidget {
  final String title;
  final List<MapEntry<String, int>> points; // label -> value, in x-order
  final Color lineColor;

  const SimpleLineChart({super.key, required this.title, required this.points, this.lineColor = AppColors.primaryBlue});

  @override
  Widget build(BuildContext context) {
    final maxValue = points.isEmpty ? 1 : points.map((p) => p.value).reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.h3),
          VGap(14),
          if (points.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 30), child: Text('डाटा उपलब्ध छैन', style: AppTextStyles.caption))
          else
            SizedBox(
              height: 160,
              child: CustomPaint(
                painter: _LinePainter(points: points, maxValue: maxValue.toDouble(), color: lineColor),
                child: Container(),
              ),
            ),
          VGap(8),
          if (points.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: points.map((p) => Expanded(child: Text(p.key, style: AppTextStyles.caption, textAlign: TextAlign.center))).toList(),
            ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<MapEntry<String, int>> points;
  final double maxValue;
  final Color color;

  _LinePainter({required this.points, required this.maxValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final stepX = points.length > 1 ? size.width / (points.length - 1) : size.width;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()
      ..color = color.withOpacity(0.08)
      ..style = PaintingStyle.fill;
    final dotPaint = Paint()..color = color;

    final path = Path();
    final fillPath = Path();
    final offsets = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final x = i * stepX;
      final y = size.height - (points[i].value / maxValue * (size.height - 20)) - 10;
      offsets.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(offsets.last.dx, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
    for (final offset in offsets) {
      canvas.drawCircle(offset, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) => oldDelegate.points != points;
}
