// ============================================================================
// FILE: simple_donut_chart.dart
// PURPOSE: A small dependency-free donut/pie chart (CustomPainter) for the
//          Admin web dashboard's "accounts by role" visualization.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'responsive_gap.dart';

class DonutSlice {
  final String label;
  final int value;
  final Color color;
  const DonutSlice({required this.label, required this.value, required this.color});
}

class SimpleDonutChart extends StatelessWidget {
  final String title;
  final List<DonutSlice> slices;

  const SimpleDonutChart({super.key, required this.title, required this.slices});

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.value);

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
          if (total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text('डाटा उपलब्ध छैन', style: AppTextStyles.caption),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 110,
                  height: 110,
                  child: CustomPaint(
                    painter: _DonutPainter(slices: slices, total: total),
                    child: Center(
                      child: Text('$total', style: AppTextStyles.numberLarge.copyWith(fontSize: 20)),
                    ),
                  ),
                ),
                HGap(16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: slices.map((s) {
                      final pct = total == 0 ? 0 : (s.value / total * 100).round();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                            HGap(8),
                            Expanded(child: Text('${s.label} (${s.value})', style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                            Text('$pct%', style: AppTextStyles.caption),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final int total;

  _DonutPainter({required this.slices, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 18.0;
    double startAngle = -3.14159265 / 2;

    for (final slice in slices) {
      if (slice.value == 0) continue;
      final sweep = (slice.value / total) * 2 * 3.14159265;
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => oldDelegate.slices != slices;
}
