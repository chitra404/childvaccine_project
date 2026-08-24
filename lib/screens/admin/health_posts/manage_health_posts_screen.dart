// ============================================================================
// FILE: manage_health_posts_screen.dart
// PURPOSE: Admin-only screen to create vaccination centers ("health posts").
//          Each post gets a short readable ID (e.g. "HP-LTP-01") that is
//          later used to link Health Officer accounts and Child records to
//          that specific center. Creating a post also seeds its inventory
//          subcollection at 0 stock for every dose-visit (see
//          HealthPostService.createHealthPost).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/services/health_post_service.dart';
import '../../../models/health_post_model.dart';
import '../../../core/utils/nepali_transliteration.dart';
import '../../../core/constants/nepal_geography.dart';

class ManageHealthPostsScreen extends StatelessWidget {
  final bool embedded;
  const ManageHealthPostsScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: Padding(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: ResponsiveContent(
          maxWidth: 700,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('स्वास्थ्य चौकीहरू', style: AppTextStyles.h2)),
                  ElevatedButton.icon(
                    onPressed: () => _showAddDialog(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('नयाँ थप्नुहोस्'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
                  ),
                ],
              ),
              VGap(16),
              Expanded(
                child: StreamBuilder<List<HealthPostModel>>(
                  stream: HealthPostService.watchAllHealthPosts(),
                  builder: (context, snap) {
                    if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                    final posts = snap.data!;
                    if (posts.isEmpty) {
                      return Center(child: Text('अहिलेसम्म कुनै केन्द्र थपिएको छैन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)));
                    }
                    return ListView.separated(
                      itemCount: posts.length,
                      separatorBuilder: (_, __) => VGap(10),
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return Container(
                          padding: EdgeInsets.all(Responsive.w(14)),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(Responsive.w(14)),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(Responsive.w(10)),
                                decoration: BoxDecoration(
                                  color: AppColors.blueTint,
                                  borderRadius: BorderRadius.circular(Responsive.w(10)),
                                ),
                                child: Icon(Icons.local_hospital_rounded, color: AppColors.primaryBlue, size: Responsive.w(22)),
                              ),
                              HGap(12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(post.name, style: AppTextStyles.bodyBold),
                                    Text(post.nameEn, style: AppTextStyles.caption),
                                    VGap(2),
                                    Text(post.fullLocationLabel, style: AppTextStyles.caption),
                                    Text('ID: ${post.id}', style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (embedded) return body;
    return Scaffold(backgroundColor: AppColors.offWhite, appBar: AppBar(title: const Text('स्वास्थ्य चौकीहरू')), body: body);
  }

  void _showAddDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController();
    final nameController = TextEditingController();
    final nameEnController = TextEditingController();
    final addressController = TextEditingController();
    final municipalityController = TextEditingController();
    final latController = TextEditingController();
    final lngController = TextEditingController();
    final phoneController = TextEditingController();
    String? selectedProvince;
    String? selectedDistrict;
    int? selectedWard;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('नयाँ स्वास्थ्य चौकी'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: idController,
                    decoration: const InputDecoration(labelText: 'केन्द्र ID (जस्तै: HP-LTP-01)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  TextFormField(
                    controller: nameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(labelText: 'नाम (नेपाली)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  TextFormField(
                    controller: nameEnController,
                    decoration: const InputDecoration(labelText: 'Name (English)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  VGap(10),
                  // ---------------- Bug 3: structured province/district/municipality/ward ----------------
                  DropdownButtonFormField<String>(
                    value: selectedProvince,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'प्रदेश'),
                    items: NepalGeography.provinces
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) => setDialogState(() {
                      selectedProvince = v;
                      selectedDistrict = null; // district list depends on province
                    }),
                    validator: (v) => v == null ? 'प्रदेश छान्नुहोस्' : null,
                  ),
                  VGap(10),
                  DropdownButtonFormField<String>(
                    value: selectedDistrict,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'जिल्ला'),
                    items: NepalGeography.districtsFor(selectedProvince)
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: selectedProvince == null ? null : (v) => setDialogState(() => selectedDistrict = v),
                    validator: (v) => v == null ? 'जिल्ला छान्नुहोस्' : null,
                  ),
                  VGap(10),
                  TextFormField(
                    controller: municipalityController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(labelText: 'नगरपालिका / गाउँपालिका'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  VGap(10),
                  DropdownButtonFormField<int>(
                    value: selectedWard,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'वार्ड नं.'),
                    items: NepalGeography.wardNumbers
                        .map((w) => DropdownMenuItem(value: w, child: Text('वार्ड नं. $w')))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedWard = v),
                    validator: (v) => v == null ? 'वार्ड छान्नुहोस्' : null,
                  ),
                  VGap(10),
                  TextFormField(
                    controller: addressController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(labelText: 'ठेगाना विवरण (टोल/स्थान)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: latController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'Latitude (जस्तै: 27.6831)'),
                          validator: (v) => double.tryParse(v ?? '') == null ? 'अंक हाल्नुहोस्' : null,
                        ),
                      ),
                      HGap(10),
                      Expanded(
                        child: TextFormField(
                          controller: lngController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          decoration: const InputDecoration(labelText: 'Longitude (जस्तै: 85.3094)'),
                          validator: (v) => double.tryParse(v ?? '') == null ? 'अंक हाल्नुहोस्' : null,
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        try {
                          final serviceEnabled = await Geolocator.isLocationServiceEnabled();
                          LocationPermission permission = await Geolocator.checkPermission();
                          if (permission == LocationPermission.denied) {
                            permission = await Geolocator.requestPermission();
                          }
                          if (!serviceEnabled || permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('लोकेसन अनुमति चाहियो - फोनको Settings बाट अन गर्नुहोस्')),
                              );
                            }
                            return;
                          }
                          final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
                          latController.text = position.latitude.toStringAsFixed(6);
                          lngController.text = position.longitude.toStringAsFixed(6);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('स्थान फेला पार्न सकिएन')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text('मेरो हालको स्थान प्रयोग गर्नुहोस्'),
                    ),
                  ),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'फोन (वैकल्पिक)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द गर्नुहोस्')),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      final adminUid = context.read<AppState>().currentUser?.uid ?? '';
                      try {
                        await HealthPostService.createHealthPost(HealthPostModel(
                          id: idController.text.trim(),
                          name: nameController.text.trim(),
                          nameEn: nameEnController.text.trim(),
                          address: addressController.text.trim(),
                          latitude: double.parse(latController.text.trim()),
                          longitude: double.parse(lngController.text.trim()),
                          phone: phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
                          createdBy: adminUid,
                          province: selectedProvince ?? '',
                          district: selectedDistrict ?? '',
                          municipality: municipalityController.text.trim(),
                          ward: selectedWard,
                        ));
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('सेव गर्नुहोस्'),
            ),
          ],
        ),
      ),
    );
  }
}
