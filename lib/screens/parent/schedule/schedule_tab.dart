// ============================================================================
// FILE: schedule_tab.dart
// PURPOSE: Shows the FULL vaccine schedule (all doses, past and future) for
//          a selected child - this is the digital version of the physical
//          "खोप तालिका" card. Lets the parent pick which child to view via
//          a dropdown-style child selector at the top, then lists every
//          dose with its status color and a "मार्क as taken" action for
//          doses that are due/overdue.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/bs_date_converter.dart';
import '../../../core/utils/nepali_styled_date_picker.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/vaccine_record_model.dart';
import '../feedback/feedback_screen.dart';

import '../../../core/widgets/responsive_gap.dart';
import '../../../core/utils/responsive.dart';
class ScheduleTab extends StatefulWidget {
  // When opened from a specific child's card (Home tab avatar, or the "My
  // Children" list), this jumps straight to that child instead of always
  // defaulting to index 0.
  final String? initialChildId;

  const ScheduleTab({super.key, this.initialChildId});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  int _selectedChildIndex = 0;
  bool _initialSelectionApplied = false;

  void _applyInitialSelection(AppState appState) {
    if (_initialSelectionApplied || widget.initialChildId == null) return;
    final index = appState.children.indexWhere((c) => c.id == widget.initialChildId);
    if (index != -1) _selectedChildIndex = index;
    _initialSelectionApplied = true;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    _applyInitialSelection(appState);

    if (appState.children.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(AppStrings.vaccineSchedule)),
        body: Center(
          child: Text('पहिले बच्चा थप्नुहोस्', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
        ),
      );
    }

    // Clamp index in case a child was removed elsewhere (defensive coding).
    if (_selectedChildIndex >= appState.children.length) _selectedChildIndex = 0;

    final selectedChild = appState.children[_selectedChildIndex];
    final schedule = appState.scheduleFor(selectedChild.id);

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.vaccineSchedule)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            // ---------------- Child selector chips ----------------
            if (appState.children.length > 1)
              Container(
                height: Responsive.w(56),
                padding: EdgeInsets.symmetric(horizontal: Responsive.w(16), vertical: Responsive.w(8)),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: appState.children.length,
                  itemBuilder: (context, index) {
                    final isSelected = index == _selectedChildIndex;
                    return Padding(
                      padding: EdgeInsets.only(right: Responsive.w(8)),
                      child: ChoiceChip(
                        label: Text(appState.children[index].name),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _selectedChildIndex = index),
                        selectedColor: AppColors.primaryBlue,
                        labelStyle: AppTextStyles.bodyBold.copyWith(
                          color: isSelected ? AppColors.white : AppColors.textDark,
                          fontSize: Responsive.sp(13),
                        ),
                        backgroundColor: AppColors.white,
                      ),
                    );
                  },
                ),
              ),

            // ---------------- Schedule list ----------------
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: schedule.length,
                itemBuilder: (context, index) {
                  final record = schedule[index];
                  return _DoseCard(
                    record: record,
                    doseNumber: index + 1,
                    onMarkTaken: () => _showConfirmTakenSheet(context, selectedChild.id, index, record.scheduledDate),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bottom sheet shown when parent taps "खोप लगाइयो भनी पुष्टि गर्नुहोस्".
  // Bug fix: this used to ALWAYS save today's date with no way to say "it
  // was actually given a few days ago" - now has the same real-date-entry
  // picker the officer's side already had, defaulting to today but
  // editable. After confirming, we also offer to open the optional
  // Feedback form - matching the client's "feedback section... not
  // compulsory" requirement.
  void _showConfirmTakenSheet(BuildContext context, String childId, int doseIndex, DateTime scheduledDate) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        DateTime selectedDate = DateTime.now();
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: EdgeInsets.all(Responsive.w(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_rounded, color: AppColors.successGreen, size: Responsive.w(48)),
                VGap(12),
                Text('खोप लगाइयो भनी पुष्टि गर्नुहुन्छ?', style: AppTextStyles.h3),
                VGap(6),
                Text(
                  'खोप वास्तविक रूपमा कहिले लगाइयो, त्यो मिति छान्नुहोस् (आज वा विगतको मिति)।',
                  style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                ),
                VGap(14),
                InkWell(
                  onTap: () async {
                    final picked = await pickNepaliStyleDate(
                      sheetContext,
                      initialDate: selectedDate,
                      firstDate: scheduledDate.subtract(const Duration(days: 90)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setSheetState(() => selectedDate = picked);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: Responsive.w(12), horizontal: Responsive.w(14)),
                    decoration: BoxDecoration(
                      color: AppColors.blueTint,
                      borderRadius: BorderRadius.circular(Responsive.w(10)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: Responsive.w(18), color: AppColors.primaryBlue),
                        HGap(8),
                        Text('लगाइएको मिति: ${BsDateConverter.formatNepali(selectedDate)}', style: AppTextStyles.bodyBold),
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
                        child: Text(AppStrings.cancel),
                      ),
                    ),
                    HGap(12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          context.read<AppState>().markDoseTaken(childId, doseIndex, takenDate: selectedDate);
                          Navigator.pop(sheetContext);
                          // Offer optional feedback right after confirming -
                          // exactly matching "there is also feedback section...
                          // but that is not compulsory to fill".
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => FeedbackScreen(childId: childId, doseIndex: doseIndex)),
                          );
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
                        child: Text(AppStrings.confirmTaken),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------- Single dose row card ----------------
class _DoseCard extends StatelessWidget {
  final VaccineRecordModel record;
  final int doseNumber;
  final VoidCallback onMarkTaken;

  const _DoseCard({required this.record, required this.doseNumber, required this.onMarkTaken});

  @override
  Widget build(BuildContext context) {
    final canMark = record.status != VaccineStatus.completed;
    final canMarkNow = record.status == VaccineStatus.dueSoon || record.status == VaccineStatus.overdue;

    return Container(
      margin: EdgeInsets.only(bottom: Responsive.w(12)),
      padding: EdgeInsets.all(Responsive.w(16)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(Responsive.w(16)),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: Responsive.w(16),
                backgroundColor: AppColors.statusTint(record.statusKey),
                child: Text('$doseNumber', style: AppTextStyles.bodyBold.copyWith(color: AppColors.statusColor(record.statusKey), fontSize: Responsive.sp(13))),
              ),
              HGap(12),
              Expanded(
                child: Text(
                  record.doseInfo.vaccineName,
                  style: AppTextStyles.bodyBold,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(status: record.status),
            ],
          ),
          VGap(12),
          const Divider(height: 1),
          VGap(12),

          _InfoRow(
            icon: Icons.timelapse_rounded,
            label: AppStrings.scheduleTiming,
            value: record.status == VaccineStatus.completed ? record.doseInfo.ageLabel : record.relativeDayLabelNepali,
            valueColor: record.status == VaccineStatus.overdue ? AppColors.nepaliRed : null,
          ),

          if (record.takenDate != null) ...[
            VGap(6),
            _InfoRow(
              icon: Icons.check_circle_rounded,
              label: 'लगाएको मिति',
              value: BsDateConverter.formatNepali(record.takenDate!),
              valueColor: AppColors.successGreen,
            ),
          ],

          if (canMark && canMarkNow) ...[
            VGap(14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onMarkTaken,
                icon: Icon(Icons.check_rounded, size: Responsive.w(18)),
                label: Text(AppStrings.markAsTaken, style: AppTextStyles.button.copyWith(fontSize: Responsive.sp(13))),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Small label+value row reused for the info lines inside each dose card.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: Responsive.w(16), color: AppColors.textGrey),
        HGap(8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label: ', style: AppTextStyles.caption),
                TextSpan(text: value, style: AppTextStyles.caption.copyWith(color: valueColor ?? AppColors.textDark, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
