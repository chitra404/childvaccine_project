// ============================================================================
// FILE: status_chip.dart
// PURPOSE: A small reusable pill-shaped badge that shows vaccine status
//          (सम्पन्न भयो / आउँदै छ / म्याद नाघेको) in the right color.
//          Used in: Schedule list, Notifications, Home dashboard, Admin reports.
// ============================================================================

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../models/vaccine_record_model.dart';
import '../utils/responsive.dart';
import 'responsive_gap.dart';

class StatusChip extends StatelessWidget {
  final VaccineStatus status;

  const StatusChip({super.key, required this.status});

  // Maps the enum to its Nepali display label.
  String _label() {
    switch (status) {
      case VaccineStatus.completed:
        return AppStrings.completed;
      case VaccineStatus.dueSoon:
        return AppStrings.dueSoonStatus;
      case VaccineStatus.overdue:
        return AppStrings.overdueStatus;
      case VaccineStatus.upcoming:
        return AppStrings.upcomingStatus;
      case VaccineStatus.skipped:
        return 'छोडिएको';
    }
  }

  String _statusKey() {
    switch (status) {
      case VaccineStatus.completed:
        return 'completed';
      case VaccineStatus.dueSoon:
        return 'dueSoon';
      case VaccineStatus.overdue:
        return 'overdue';
      case VaccineStatus.upcoming:
        return 'upcoming';
      case VaccineStatus.skipped:
        return 'skipped';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.statusColor(_statusKey());
    final tint = AppColors.statusTint(_statusKey());

    return Container(
      padding: EdgeInsets.symmetric(horizontal: Responsive.w(10), vertical: Responsive.w(5)),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(Responsive.w(20)),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: Responsive.w(7),
            height: Responsive.w(7),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          HGap(6),
          Text(_label(), style: AppTextStyles.chip.copyWith(color: color)),
        ],
      ),
    );
  }
}
