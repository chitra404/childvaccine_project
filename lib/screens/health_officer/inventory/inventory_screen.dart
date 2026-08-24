// ============================================================================
// FILE: inventory_screen.dart
// PURPOSE: Lets a Health Officer view and update their OWN health post's
//          vaccine stock counts, one row per dose-visit (matches the same
//          "पटक" buckets used in vaccine_schedule_data.dart). This same
//          stock data is what powers the parent Map screen's "which nearby
//          post currently has the vaccine my child needs" filter.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/constants/vaccine_schedule_data.dart';
import '../../../core/services/health_post_service.dart';
import '../../../models/health_post_model.dart';

class InventoryScreen extends StatefulWidget {
  final bool embedded; // true when shown as a bottom-nav tab (no own AppBar)
  const InventoryScreen({super.key, this.embedded = false});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String doseNumber, int currentStock) {
    return _controllers.putIfAbsent(doseNumber, () => TextEditingController(text: '$currentStock'));
  }

  Future<void> _save(String healthPostId, String doseNumber, String uid) async {
    final controller = _controllers[doseNumber];
    if (controller == null) return;
    final value = int.tryParse(controller.text.trim());
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('मान्य स्टक संख्या हाल्नुहोस्')),
      );
      return;
    }
    await HealthPostService.updateStock(healthPostId, doseNumber, value, uid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('स्टक अपडेट भयो'), backgroundColor: AppColors.successGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final healthPostId = appState.currentUser?.healthPostId;
    final uid = appState.currentUser?.uid ?? '';

    final body = healthPostId == null
        ? Center(child: Text('कुनै खोप केन्द्र तोकिएको छैन', style: AppTextStyles.body))
        : SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(Responsive.w(20)),
              child: ResponsiveContent(
                maxWidth: 700,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('इन्भेन्टरी व्यवस्थापन', style: AppTextStyles.h2),
                    VGap(4),
                    Text('हरेक भेटको लागि उपलब्ध खोपको संख्या अपडेट गर्नुहोस्', style: AppTextStyles.caption),
                    VGap(20),
                    StreamBuilder<List<InventoryItemModel>>(
                      stream: HealthPostService.watchInventory(healthPostId),
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final stockByName = {for (final item in snap.data!) item.vaccineName: item.stock};

                        return Column(
                          children: VaccineScheduleData.schedule.map((dose) {
                            final stock = stockByName[dose.vaccineName] ?? 0;
                            final controller = _controllerFor(dose.doseNumber, stock);
                            final isLow = stock <= 5;
                            return Container(
                              margin: EdgeInsets.only(bottom: Responsive.w(12)),
                              padding: EdgeInsets.all(Responsive.w(14)),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(Responsive.w(14)),
                                border: Border.all(color: isLow ? AppColors.nepaliRed.withOpacity(0.4) : AppColors.divider),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(Responsive.w(6)),
                                        decoration: BoxDecoration(
                                          color: AppColors.blueTint,
                                          borderRadius: BorderRadius.circular(Responsive.w(8)),
                                        ),
                                        child: Text('खोप नं. ${dose.doseNumber}', style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue)),
                                      ),
                                      if (isLow) ...[
                                        HGap(8),
                                        Icon(Icons.warning_amber_rounded, size: Responsive.w(16), color: AppColors.nepaliRed),
                                        HGap(4),
                                        Text('न्यून स्टक', style: AppTextStyles.caption.copyWith(color: AppColors.nepaliRed)),
                                      ],
                                    ],
                                  ),
                                  VGap(8),
                                  Text(dose.vaccineName, style: AppTextStyles.bodyBold),
                                  VGap(12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: controller,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(labelText: 'स्टक संख्या', isDense: true),
                                        ),
                                      ),
                                      HGap(10),
                                      ElevatedButton(
                                        onPressed: () => _save(healthPostId, dose.doseNumber, uid),
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
                                        child: const Text('सेव'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(title: const Text('इन्भेन्टरी')),
      body: body,
    );
  }
}
