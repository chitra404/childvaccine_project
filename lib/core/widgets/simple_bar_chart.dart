// ============================================================================
// FILE: simple_bar_chart.dart
// PURPOSE: A small, dependency-free horizontal bar chart (built with plain
//          Flutter CustomPainter, no external chart package) used to give
//          the Admin's WEB dashboard richer data visualization than the
//          mobile version, per the request: "web version should ... have
//          little more data visualisation". Kept deliberately simple/safe
//          rather than adding an unverified pub.dev charting dependency.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'responsive_gap.dart';

class SimpleBarChart extends StatelessWidget {
  final String title;
  final List<MapEntry<String, int>> entries; // label -> value
  final Color barColor;

  const SimpleBarChart({super.key, required this.title, required this.entries, this.barColor = AppColors.primaryBlue});

  @override
  Widget build(BuildContext context) {
    final maxValue = entries.isEmpty ? 1 : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30);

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
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text('डाटा उपलब्ध छैन', style: AppTextStyles.caption),
            )
          else
            ...entries.map((entry) {
              final fraction = entry.value / maxValue;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(entry.key, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) => Stack(
                          children: [
                            Container(height: 18, decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(6))),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              height: 18,
                              width: constraints.maxWidth * fraction,
                              decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(6)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text('${entry.value}', textAlign: TextAlign.right, style: AppTextStyles.bodyBold),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
