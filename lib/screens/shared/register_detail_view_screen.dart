// ============================================================================
// FILE: register_detail_view_screen.dart
// PURPOSE: Shows a child's COMPLETE record laid out like the official
//          Nepal health-post paper vaccination register (सेवा दर्ता न.,
//          जाति कोड, आमा बुबाको नामथर, गाउ/टोल, then every vaccine with its
//          BS date given or "बाँकी"/pending) - this is what Admin and
//          Health Officer open to see a child "in full detail like that
//          register format".
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/bs_date_converter.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../core/constants/register_vaccine_map.dart';
import '../../models/child_model.dart';
import '../../models/vaccine_record_model.dart';

class RegisterDetailViewScreen extends StatelessWidget {
  final ChildModel child;
  const RegisterDetailViewScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final schedule = appState.scheduleFor(child.id);

    VaccineRecordModel? recordForDose(String? doseNumber) {
      if (doseNumber == null) return null;
      try {
        return schedule.firstWhere((r) => r.doseInfo.doseNumber == doseNumber);
      } catch (_) {
        return null;
      }
    }

    // "पूर्ण खोप लगाएको" (fully immunized) date - the latest takenDate
    // among all doses, only shown once every applicable dose is complete.
    final applicableDoses = schedule; // already gender-filtered by ScheduleCalculator
    final allComplete = applicableDoses.isNotEmpty && applicableDoses.every((r) => r.takenDate != null);
    DateTime? fullyImmunizedDate;
    if (allComplete) {
      fullyImmunizedDate = applicableDoses.map((r) => r.takenDate!).reduce((a, b) => a.isAfter(b) ? a : b);
    }

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(title: const Text('पूर्ण खोप रेकर्ड (Register View)')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(Responsive.w(20)),
          children: [
            ResponsiveContent(
              maxWidth: 800,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------------- Header info block (matches register columns) ----------------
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
                        Row(
                          children: [
                            Expanded(child: Text(child.name, style: AppTextStyles.h2)),
                            if (child.childCode.isNotEmpty)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: Responsive.w(10), vertical: Responsive.w(4)),
                                decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
                                child: Text('ID: ${child.childCode}', style: AppTextStyles.bodyBold.copyWith(color: AppColors.primaryBlue)),
                              ),
                          ],
                        ),
                        if (child.nameEn.isNotEmpty) Text(child.nameEn, style: AppTextStyles.caption),
                        VGap(14),
                        _RegRow('जन्मदर्ता नं. (Birth Reg. No.)', child.serviceRegNo.isEmpty ? '-' : child.serviceRegNo),
                        _RegRow('जाति कोड', child.casteCode.isEmpty ? '-' : child.casteCode),
                        _RegRow('लिङ्ग', child.gender == 'female' ? 'म (महिला)' : 'पु (पुरुष)'),
                        _RegRow('जन्म मिति (वि.सं.)', BsDateConverter.formatNepali(child.dateOfBirth)),
                        _RegRow(
                          'जन्म स्थान',
                          child.birthPlace == 'hospital'
                              ? 'अस्पताल${(child.birthHospitalName?.isNotEmpty ?? false) ? ' (${child.birthHospitalName})' : ''}'
                              : 'घर',
                        ),
                        _RegRow('आमा/बुबाको नामथर', child.parentsName.isEmpty ? '-' : child.parentsName),
                        _RegRow('गाउ/टोल', child.tole.isEmpty ? '-' : child.tole),
                        _RegRow('ठेगाना', child.address),
                        _RegRow('सम्पर्क फोन नं.', child.parentContact),
                        _RegRow('खोप केन्द्र', child.healthPostId ?? '-'),
                        if (child.remarks.isNotEmpty) _RegRow('कैफियत', child.remarks),
                        _RegRow(
                          'पूर्ण खोप लगाएको मिति',
                          fullyImmunizedDate != null ? BsDateConverter.formatNepali(fullyImmunizedDate) : 'अझै पूरा भएको छैन',
                          valueColor: fullyImmunizedDate != null ? AppColors.successGreen : AppColors.textGrey,
                        ),
                      ],
                    ),
                  ),
                  VGap(20),

                  Text('खोप विवरण (BS मिति अनुसार)', style: AppTextStyles.h3),
                  VGap(10),

                  // ---------------- Vaccine-by-vaccine table, official register order ----------------
                  ...RegisterVaccineMap.rows.map((row) {
                    final record = recordForDose(row.doseNumber);
                    String valueText;
                    Color valueColor;
                    if (row.doseNumber == null) {
                      valueText = 'लागू छैन';
                      valueColor = AppColors.textGrey;
                    } else if (record == null) {
                      valueText = 'लागू छैन';
                      valueColor = AppColors.textGrey;
                    } else if (record.takenDate != null) {
                      valueText = BsDateConverter.formatNepali(record.takenDate!);
                      valueColor = AppColors.successGreen;
                    } else if (record.skipReason != null) {
                      valueText = 'स्थगित - ${skipReasonLabel(record.skipReason!)}';
                      valueColor = AppColors.nepaliRed;
                    } else {
                      valueText = 'बाँकी';
                      valueColor = AppColors.warmYellow;
                    }

                    return Container(
                      margin: EdgeInsets.only(bottom: Responsive.w(8)),
                      padding: EdgeInsets.symmetric(horizontal: Responsive.w(14), vertical: Responsive.w(10)),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(Responsive.w(10)),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: Text(row.label, style: AppTextStyles.body)),
                          Expanded(flex: 2, child: Text(valueText, style: AppTextStyles.bodyBold.copyWith(color: valueColor), textAlign: TextAlign.right)),
                        ],
                      ),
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
}

class _RegRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _RegRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: AppTextStyles.caption)),
          Expanded(flex: 3, child: Text(value, style: AppTextStyles.bodyBold.copyWith(color: valueColor), textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}
