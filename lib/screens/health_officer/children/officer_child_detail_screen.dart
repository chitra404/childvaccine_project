// ============================================================================
// FILE: officer_child_detail_screen.dart
// PURPOSE: Shows one child's full vaccine schedule to the Health Officer,
//          with buttons to mark each pending dose as TAKEN (verified by
//          officer, saved against their health post) or SKIPPED (with a
//          reason, which automatically reschedules it to a suitable date).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/bs_date_converter.dart';
import '../../../core/utils/nepali_styled_date_picker.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/child_model.dart';
import '../../../models/vaccine_record_model.dart';
import '../../shared/register_detail_view_screen.dart';

class OfficerChildDetailScreen extends StatelessWidget {
  final ChildModel child;
  const OfficerChildDetailScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final schedule = appState.scheduleFor(child.id);
    final healthPostId = appState.currentUser?.healthPostId ?? '';

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text(child.name),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterDetailViewScreen(child: child))),
            icon: const Icon(Icons.description_outlined),
            tooltip: 'पूर्ण रेकर्ड (Register View)',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(Responsive.w(20)),
          children: [
            ResponsiveContent(
              maxWidth: 700,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(Responsive.w(16)),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(Responsive.w(14)),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(child.name, style: AppTextStyles.h3),
                        if (child.nameEn.isNotEmpty) Text(child.nameEn, style: AppTextStyles.caption),
                        VGap(6),
                        Text('${child.ageLabelNepali} · ${child.gender == "female" ? "बालिका" : "बालक"}', style: AppTextStyles.body),
                        VGap(4),
                        Text('सम्पर्क: ${child.parentContact}', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  VGap(18),
                  Text('खोप तालिका', style: AppTextStyles.h3),
                  VGap(10),
                  ...schedule.asMap().entries.map((entry) {
                    final index = entry.key;
                    final record = entry.value;
                    return _DoseCard(
                      record: record,
                      onMarkTaken: record.status == VaccineStatus.completed
                          ? null
                          : () => _showMarkTakenDialog(context, appState, child.id, index, healthPostId),
                      onMarkSkipped: record.status == VaccineStatus.completed
                          ? null
                          : () => _showSkipDialog(context, appState, child.id, index, healthPostId),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bug fix: officer used to tap "taken" and it silently stamped
  // DateTime.now(), even if the dose was actually given a few days ago
  // (e.g. entering a delayed report). Now asks for the real date first.
  void _showMarkTakenDialog(
    BuildContext context,
    AppState appState,
    String childId,
    int index,
    String healthPostId,
  ) {
    DateTime pickedDate = DateTime.now();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.all(Responsive.w(24)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('खोप लगाइएको मिति', style: AppTextStyles.h3),
                  VGap(6),
                  Text(
                    'खोप वास्तविक रूपमा कहिले लगाइयो, त्यो मिति छान्नुहोस् (आज वा विगतको मिति)।',
                    style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                  ),
                  VGap(16),
                  InkWell(
                    onTap: () async {
                      final picked = await pickNepaliStyleDate(
                        sheetContext,
                        initialDate: pickedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 365 * 6)),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setSheetState(() => pickedDate = picked);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: Responsive.w(14), vertical: Responsive.w(14)),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.skippedGrey),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: Responsive.w(18), color: AppColors.primaryBlue),
                          HGap(10),
                          Text(BsDateConverter.formatNepali(pickedDate), style: AppTextStyles.bodyBold),
                        ],
                      ),
                    ),
                  ),
                  VGap(20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          child: const Text('रद्द गर्नुहोस्'),
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            appState.markDoseTakenByOfficer(
                              childId,
                              index,
                              healthPostId: healthPostId,
                              takenDate: pickedDate,
                            );
                            Navigator.pop(sheetContext);
                          },
                          child: const Text('पुष्टि गर्नुहोस्'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSkipDialog(BuildContext context, AppState appState, String childId, int index, String healthPostId) {
    SkipReason selected = SkipReason.childSick;
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('खोप छोड्नुको कारण'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...SkipReason.values.map((reason) => RadioListTile<SkipReason>(
                    contentPadding: EdgeInsets.zero,
                    value: reason,
                    groupValue: selected,
                    title: Text(skipReasonLabel(reason), style: AppTextStyles.body),
                    onChanged: (v) => setDialogState(() => selected = v!),
                  )),
              VGap(8),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(labelText: 'थप टिप्पणी (वैकल्पिक)', isDense: true),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द गर्नुहोस्')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
              onPressed: () {
                appState.markDoseSkipped(
                  childId,
                  index,
                  selected,
                  note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                  healthPostId: healthPostId,
                );
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('खोप स्थगित र पुन: तालिका बनाइयो'), backgroundColor: AppColors.warmYellow),
                );
              },
              child: const Text('पुष्टि गर्नुहोस्'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoseCard extends StatelessWidget {
  final VaccineRecordModel record;
  final VoidCallback? onMarkTaken;
  final VoidCallback? onMarkSkipped;

  const _DoseCard({required this.record, this.onMarkTaken, this.onMarkSkipped});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: Responsive.w(12)),
      padding: EdgeInsets.all(Responsive.w(14)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(Responsive.w(14)),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('खोप नं. ${record.doseInfo.doseNumber}', style: AppTextStyles.bodyBold)),
              StatusChip(status: record.status),
            ],
          ),
          VGap(6),
          Text(record.doseInfo.vaccineName, style: AppTextStyles.body),
          VGap(4),
          Text('मिति (वि.सं.): ${BsDateConverter.formatNepali(record.scheduledDate)}', style: AppTextStyles.caption),
          if (record.skipReason != null) ...[
            VGap(4),
            Text('छोडिएको कारण: ${skipReasonLabel(record.skipReason!)}', style: AppTextStyles.caption.copyWith(color: AppColors.nepaliRed)),
          ],
          if (onMarkTaken != null || onMarkSkipped != null) ...[
            VGap(10),
            Row(
              children: [
                if (onMarkTaken != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onMarkTaken,
                      icon: Icon(Icons.check_circle_outline_rounded, size: Responsive.w(18), color: AppColors.successGreen),
                      label: const Text('लगाइयो'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.successGreen),
                    ),
                  ),
                if (onMarkTaken != null && onMarkSkipped != null) HGap(10),
                if (onMarkSkipped != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onMarkSkipped,
                      icon: Icon(Icons.event_busy_rounded, size: Responsive.w(18), color: AppColors.nepaliRed),
                      label: const Text('छोड्नुहोस्'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.nepaliRed),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
