// ============================================================================
// FILE: staff_add_child_screen.dart
// PURPOSE: Lets a Health Officer OR an Admin register a child directly at
//          the health post (a "walk-in" registration, for parents without
//          the app, or paper-record migration) - this fixes the reported
//          gap: "health post should allow to add child also with parent
//          name added etc with tick mark which one get what vaccine also
//          while creating it".
//
//          Differences from the parent's own Add Child screen:
//          - Collects the PARENT'S NAME as free text (there may be no
//            linked parent account at all).
//          - Shows every dose in the national schedule as a checkbox so
//            staff can tick off doses the child has ALREADY received
//            elsewhere (e.g. transferring a paper card) - those are
//            immediately marked taken + verified instead of appearing as
//            pending/overdue.
//          - Health Officer: healthPostId is fixed to their own assigned
//            post (no picker shown). Admin: shows a Health Post dropdown
//            since an admin isn't tied to one specific post.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/constants/vaccine_schedule_data.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validation_helper.dart';
import '../../core/utils/nepali_styled_date_picker.dart';
import '../../core/utils/bs_date_converter.dart';
import '../../core/utils/nepali_transliteration.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../core/services/health_post_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/constants/nepal_geography.dart';
import '../../models/child_model.dart';
import '../../models/health_post_model.dart';

class StaffAddChildScreen extends StatefulWidget {
  // If provided (Health Officer case), the health post is fixed and no
  // dropdown is shown. If null (Admin case), a dropdown lets them choose.
  final String? fixedHealthPostId;

  const StaffAddChildScreen({super.key, this.fixedHealthPostId});

  @override
  State<StaffAddChildScreen> createState() => _StaffAddChildScreenState();
}

class _StaffAddChildScreenState extends State<StaffAddChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nameEnController = TextEditingController();
  final _parentNameController = TextEditingController();
  final _contactController = TextEditingController();
  // Bug 2: parent email (optional, but at least one of email/phone must be
  // given) - used to auto-link this child to an existing parent account,
  // or create a new one and send a free Firebase password-reset link.
  final _parentEmailController = TextEditingController();
  final _addressController = TextEditingController();
  // Official government register fields (see register_vaccine_map.dart /
  // register_detail_view_screen.dart for where these are used/displayed)
  final _serviceRegNoController = TextEditingController();
  final _casteCodeController = TextEditingController();
  final _toleController = TextEditingController();
  final _remarksController = TextEditingController();

  String _birthPlace = 'home';
  final _birthHospitalNameController = TextEditingController();

  // Bug 3: cascading address picker state (admin case only)
  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedMunicipality;
  int? _selectedWard;

  DateTime? _selectedDOB;
  String _gender = 'male';
  String? _selectedHealthPostId;
  bool _isSaving = false;

  // doseNumber -> ticked (already taken elsewhere)
  final Set<String> _alreadyTakenDoseNumbers = {};
  // doseNumber -> the actual date it was given (Bug fix: was always today)
  final Map<String, DateTime> _alreadyTakenDoseDates = {};

  @override
  void initState() {
    super.initState();
    _selectedHealthPostId = widget.fixedHealthPostId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameEnController.dispose();
    _parentNameController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _serviceRegNoController.dispose();
    _casteCodeController.dispose();
    _toleController.dispose();
    _remarksController.dispose();
    _birthHospitalNameController.dispose();
    _parentEmailController.dispose();
    super.dispose();
  }

  Future<void> _pickDOB() async {
    final now = DateTime.now();
    final picked = await pickNepaliStyleDate(
      context,
      initialDate: DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(now.year - 12),
      lastDate: now,
    );
    if (picked != null) setState(() => _selectedDOB = picked);
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDOB == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('जन्म मिति छान्नुहोस्')));
      return;
    }
    if (_selectedHealthPostId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('खोप केन्द्र छान्नुहोस्')));
      return;
    }
    if (_birthPlace == 'hospital' && _birthHospitalNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('अस्पतालको नाम लेख्नुहोस्')));
      return;
    }
    if (_contactController.text.trim().isEmpty && _parentEmailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('अभिभावकको फोन नम्बर वा इमेल मध्ये कम्तिमा एउटा हाल्नुहोस्')),
      );
      return;
    }

    setState(() => _isSaving = true);

    // ---------------- Bug 2: auto-link to existing parent, or create one ----------------
    ParentLinkResult parentLink;
    try {
      parentLink = await AuthService.createOrLinkParentForChild(
        name: _parentNameController.text.trim(),
        email: _parentEmailController.text.trim().isEmpty ? null : _parentEmailController.text.trim(),
        phone: _contactController.text.trim().isEmpty ? null : _contactController.text.trim(),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('अभिभावक खाता जोड्न सकिएन, फेरि प्रयास गर्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
      return;
    }

    final child = ChildModel(
      id: 'CHD${DateTime.now().millisecondsSinceEpoch}',
      childCode: ChildModel.generateChildCode(),
      name: _nameController.text.trim(),
      nameEn: _nameEnController.text.trim(),
      gender: _gender,
      dateOfBirth: _selectedDOB!,
      parentContact: _contactController.text.trim(),
      address: _addressController.text.trim(),
      parentId: parentLink.user.uid, // Bug 2: auto-linked to existing or newly-created parent account
      healthPostId: _selectedHealthPostId,
      serviceRegNo: _serviceRegNoController.text.trim(),
      casteCode: _casteCodeController.text.trim(),
      parentsName: _parentNameController.text.trim(),
      tole: _toleController.text.trim(),
      remarks: _remarksController.text.trim(),
      birthPlace: _birthPlace,
      birthHospitalName: _birthPlace == 'hospital' ? _birthHospitalNameController.text.trim() : null,
    );

    // Map ticked dose numbers -> their index in THIS child's gender-filtered
    // schedule (must match ScheduleCalculator's own filtering, since a boy's
    // schedule excludes the HPV row entirely). Also carry over the actual
    // date each was given (Bug fix: was always stamped as today).
    final genderFilteredDoses = VaccineScheduleData.scheduleFor(_gender);
    final alreadyTakenIndexes = <int>[];
    final alreadyTakenDates = <int, DateTime>{};
    for (int i = 0; i < genderFilteredDoses.length; i++) {
      final doseNo = genderFilteredDoses[i].doseNumber;
      if (_alreadyTakenDoseNumbers.contains(doseNo)) {
        alreadyTakenIndexes.add(i);
        if (_alreadyTakenDoseDates[doseNo] != null) {
          alreadyTakenDates[i] = _alreadyTakenDoseDates[doseNo]!;
        }
      }
    }

    try {
      await context.read<AppState>().addChild(
            child,
            alreadyTakenDoseIndexes: alreadyTakenIndexes,
            alreadyTakenDoseDates: alreadyTakenDates,
          );
      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('दर्ता भयो!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${child.name} को खोप ID:', style: AppTextStyles.body),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(10)),
                child: Text(child.childCode, textAlign: TextAlign.center, style: AppTextStyles.h1.copyWith(color: AppColors.primaryBlue)),
              ),
              const SizedBox(height: 12),
              Text('यो ID अर्को कुनै पनि खोप केन्द्रबाट यो बच्चालाई खोज्न प्रयोग गर्न सकिन्छ।', style: AppTextStyles.caption),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              // ---------------- Bug 2: parent account status ----------------
              if (parentLink.linkedExisting)
                Text('यो बच्चा पहिले नै भएको अभिभावक खातामा जोडियो (${parentLink.user.email.contains('@no-email') ? parentLink.user.phone : parentLink.user.email}).', style: AppTextStyles.body)
              else if (parentLink.generatedPassword != null) ...[
                Text('नयाँ अभिभावक खाता बन्यो (इमेल थिएन)। यो पासवर्ड अभिभावकलाई भन्नुहोस्:', style: AppTextStyles.bodyBold),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(10)),
                  child: Text(parentLink.generatedPassword!, textAlign: TextAlign.center, style: AppTextStyles.h2.copyWith(color: AppColors.primaryBlue)),
                ),
                const SizedBox(height: 8),
                Text('फोन नम्बर: ${parentLink.user.phone}', style: AppTextStyles.caption),
              ] else
                Text('नयाँ अभिभावक खाता बन्यो। पासवर्ड सेट गर्ने लिङ्क ${parentLink.user.email} मा पठाइयो।', style: AppTextStyles.body),
            ],
          ),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('बुझें'))],
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('सेव गर्न सकिएन, फेरि प्रयास गर्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduleForGender = VaccineScheduleData.scheduleFor(_gender);

    return Scaffold(
      appBar: AppBar(title: const Text('बच्चा दर्ता गर्नुहोस्')),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.w(20)),
          child: ResponsiveContent(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(Responsive.w(14)),
                    decoration: BoxDecoration(
                      color: AppColors.blueTint,
                      borderRadius: BorderRadius.circular(Responsive.w(12)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: AppColors.primaryBlue, size: Responsive.w(20)),
                        HGap(10),
                        Expanded(
                          child: Text(
                            'यो केन्द्रमा प्रत्यक्ष ल्याइएको बच्चाको लागि हो (अभिभावकसँग एप नभएको बेला प्रयोग गर्नुहोस्)',
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  VGap(20),

                  Text(AppStrings.childName, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _nameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'जस्तै: आदित्य शर्मा'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'नाम आवश्यक छ' : null,
                  ),
                  VGap(16),

                  Text(AppStrings.childNameEnglish, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _nameEnController,
                    decoration: const InputDecoration(hintText: 'e.g. Aditya Sharma'),
                    validator: ValidationHelper.validateName,
                  ),
                  VGap(16),

                  // ---------------- Parent's Name (new - staff walk-in registration) ----------------
                  Text('अभिभावकको नाम', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _parentNameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'जस्तै: राम शर्मा (बच्चा ल्याउने अभिभावक)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'अभिभावकको नाम आवश्यक छ' : null,
                  ),
                  VGap(16),

                  // ---------------- Official register fields ----------------
                  // Bug fix: was "सेवा दर्ता नं." (health post's own paper
                  // register serial). Replaced with the birth registration
                  // number since that's the ID actually issued to every
                  // child by the ward office and is what parents have on
                  // hand — the field/controller are still named
                  // serviceRegNo internally so the rest of the app
                  // (register_detail_view_screen, ChildModel.toMap/fromMap,
                  // Firestore documents) doesn't need any schema change.
                  Text('जन्मदर्ता नं. (Birth Registration No.) (वैकल्पिक)', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _serviceRegNoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'जन्मदर्ता प्रमाणपत्रको नं.'),
                  ),
                  VGap(16),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('जाति कोड (वैकल्पिक)', style: AppTextStyles.bodyBold),
                            VGap(8),
                            TextFormField(controller: _casteCodeController),
                          ],
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('गाउ/टोल (वैकल्पिक)', style: AppTextStyles.bodyBold),
                            VGap(8),
                            TextFormField(controller: _toleController, inputFormatters: [NepaliTransliterationFormatter()]),
                          ],
                        ),
                      ),
                    ],
                  ),
                  VGap(16),

                  Text(AppStrings.dateOfBirth, style: AppTextStyles.bodyBold),
                  VGap(8),
                  InkWell(
                    onTap: _pickDOB,
                    borderRadius: BorderRadius.circular(Responsive.w(12)),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: Responsive.w(16), vertical: Responsive.w(16)),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(Responsive.w(12)),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_month_rounded, color: AppColors.skyBlue, size: Responsive.w(22)),
                          HGap(12),
                          Text(
                            _selectedDOB == null
                                ? 'मिति छान्नुहोस्'
                                : BsDateConverter.formatNepali(_selectedDOB!),
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                  VGap(16),

                  Text(AppStrings.gender, style: AppTextStyles.bodyBold),
                  VGap(8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _gender = 'male'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _gender == 'male' ? AppColors.skyBlue.withOpacity(0.15) : null,
                            side: BorderSide(color: _gender == 'male' ? AppColors.skyBlue : AppColors.divider),
                          ),
                          child: Text(AppStrings.male),
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _gender = 'female'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _gender == 'female' ? AppColors.nepaliRed.withOpacity(0.1) : null,
                            side: BorderSide(color: _gender == 'female' ? AppColors.nepaliRed : AppColors.divider),
                          ),
                          child: Text(AppStrings.female),
                        ),
                      ),
                    ],
                  ),
                  VGap(16),

                  Text(AppStrings.parentContact, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(hintText: 'e.g. 9841234567 (इमेल दिएमा वैकल्पिक)', counterText: ''),
                    validator: ValidationHelper.validatePhoneNumberOptional,
                  ),
                  VGap(16),

                  // ---------------- Bug 2: parent email, used to auto-link/create account ----------------
                  Text('अभिभावकको इमेल (वैकल्पिक)', style: AppTextStyles.bodyBold),
                  VGap(4),
                  Text(
                    'यदि यो इमेल/फोनको खाता पहिले नै छ भने बच्चा त्यही खातामा जोडिनेछ। नयाँ भए फोनको खोप एप खाता बन्नेछ - इमेल दिएमा पासवर्ड सेट गर्ने लिङ्क त्यहाँ पठाइनेछ।',
                    style: AppTextStyles.caption,
                  ),
                  VGap(8),
                  TextFormField(
                    controller: _parentEmailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'name@example.com (वैकल्पिक)'),
                    validator: ValidationHelper.validateEmailOptional,
                  ),
                  VGap(16),

                  Text(AppStrings.address, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(hintText: 'e.g. Sanepa, Lalitpur'),
                    validator: ValidationHelper.validateAddress,
                  ),
                  VGap(16),

                  // ---------------- Birth place (home / hospital) ----------------
                  Text('बच्चा जन्मेको स्थान', style: AppTextStyles.bodyBold),
                  VGap(8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _birthPlace == 'home' ? AppColors.blueTint : null,
                            side: BorderSide(color: _birthPlace == 'home' ? AppColors.primaryBlue : AppColors.skippedGrey),
                          ),
                          onPressed: () => setState(() => _birthPlace = 'home'),
                          child: Text('घरमा जन्मेको', style: AppTextStyles.bodyBold),
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _birthPlace == 'hospital' ? AppColors.blueTint : null,
                            side: BorderSide(color: _birthPlace == 'hospital' ? AppColors.primaryBlue : AppColors.skippedGrey),
                          ),
                          onPressed: () => setState(() => _birthPlace = 'hospital'),
                          child: Text('अस्पतालमा जन्मेको', style: AppTextStyles.bodyBold),
                        ),
                      ),
                    ],
                  ),
                  if (_birthPlace == 'hospital') ...[
                    VGap(12),
                    Text('अस्पतालको नाम', style: AppTextStyles.bodyBold),
                    VGap(8),
                    TextFormField(
                      controller: _birthHospitalNameController,
                      inputFormatters: [NepaliTransliterationFormatter()],
                      decoration: const InputDecoration(hintText: 'जस्तै: पाटन अस्पताल'),
                      validator: (v) => _birthPlace == 'hospital' && (v == null || v.trim().isEmpty)
                          ? 'अस्पतालको नाम आवश्यक छ'
                          : null,
                    ),
                  ],
                  VGap(16),

                  // ---------------- Health Post (fixed for officer, dropdown for admin) ----------------
                  if (widget.fixedHealthPostId == null) ...[
                    Text('स्वास्थ्य केन्द्रको स्थान छान्नुहोस्', style: AppTextStyles.bodyBold),
                    VGap(8),
                    DropdownButtonFormField<String>(
                      value: _selectedProvince,
                      isExpanded: true,
                      decoration: const InputDecoration(hintText: 'प्रदेश'),
                      items: NepalGeography.provinces.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                      onChanged: (v) => setState(() {
                        _selectedProvince = v;
                        _selectedDistrict = null;
                        _selectedMunicipality = null;
                        _selectedWard = null;
                        _selectedHealthPostId = null;
                      }),
                    ),
                    VGap(10),
                    DropdownButtonFormField<String>(
                      value: _selectedDistrict,
                      isExpanded: true,
                      decoration: const InputDecoration(hintText: 'जिल्ला'),
                      items: NepalGeography.districtsFor(_selectedProvince)
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: _selectedProvince == null
                          ? null
                          : (v) => setState(() {
                                _selectedDistrict = v;
                                _selectedMunicipality = null;
                                _selectedWard = null;
                                _selectedHealthPostId = null;
                              }),
                    ),
                    VGap(10),
                    Text('खोप केन्द्र (Health Post)', style: AppTextStyles.bodyBold),
                    VGap(8),
                    StreamBuilder<List<HealthPostModel>>(
                      stream: HealthPostService.watchAllHealthPosts(),
                      builder: (context, snap) {
                        final allPosts = snap.data ?? [];

                        // Bug fix: municipality dropdown was missing entirely
                        // before, so picking one could never narrow anything.
                        // Options are built from real municipality names
                        // already saved on posts in this district - not
                        // hardcoded (Nepal's 753 municipalities/VDCs aren't
                        // something to fake a list of).
                        final postsInDistrict = _selectedDistrict == null
                            ? allPosts
                            : allPosts.where((p) => p.district.isEmpty || p.district == _selectedDistrict).toList();
                        final municipalities = postsInDistrict.map((p) => p.municipality).where((m) => m.isNotEmpty).toSet().toList()..sort();

                        final posts = allPosts.where((p) {
                          if (_selectedDistrict != null && p.district.isNotEmpty && p.district != _selectedDistrict) return false;
                          if (_selectedMunicipality != null && p.municipality.isNotEmpty && p.municipality != _selectedMunicipality) return false;
                          if (_selectedWard != null && p.ward != null && p.ward != _selectedWard) return false;
                          return true;
                        }).toList();

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (municipalities.isNotEmpty) ...[
                              DropdownButtonFormField<String>(
                                value: municipalities.contains(_selectedMunicipality) ? _selectedMunicipality : null,
                                isExpanded: true,
                                decoration: const InputDecoration(hintText: 'नगरपालिका / गाउँपालिका (वैकल्पिक)'),
                                items: municipalities.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                                onChanged: (v) => setState(() {
                                  _selectedMunicipality = v;
                                  _selectedHealthPostId = null;
                                }),
                              ),
                              VGap(10),
                            ],
                            DropdownButtonFormField<int>(
                              value: _selectedWard,
                              isExpanded: true,
                              decoration: const InputDecoration(hintText: 'वार्ड नं. (वैकल्पिक)'),
                              items: NepalGeography.wardNumbers.map((w) => DropdownMenuItem(value: w, child: Text('वार्ड नं. $w'))).toList(),
                              onChanged: (v) => setState(() {
                                _selectedWard = v;
                                _selectedHealthPostId = null;
                              }),
                            ),
                            VGap(10),
                            DropdownButtonFormField<String>(
                              value: posts.any((p) => p.id == _selectedHealthPostId) ? _selectedHealthPostId : null,
                              isExpanded: true,
                              decoration: const InputDecoration(hintText: 'खोप केन्द्र छान्नुहोस्'),
                              items: posts
                                  .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} - ${p.fullLocationLabel}', overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) => setState(() => _selectedHealthPostId = v),
                              validator: (v) => v == null ? 'खोप केन्द्र छान्नुहोस्' : null,
                            ),
                          ],
                        );
                      },
                    ),
                    VGap(16),
                  ],

                  Text('कैफियत (वैकल्पिक)', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _remarksController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'कुनै थप टिप्पणी'),
                  ),
                  VGap(16),

                  // ---------------- Tick-mark already-taken doses ----------------
                  Text('पहिले नै लगाइसकेको खोप (भए मात्र) छान्नुहोस्', style: AppTextStyles.bodyBold),
                  VGap(4),
                  Text('कागजी रेकर्ड ट्रान्सफर गर्दा उपयोगी - छानिएका खोपहरू तुरुन्तै "लगाइयो" भनी दर्ता हुनेछन्', style: AppTextStyles.caption),
                  VGap(10),
                  ...scheduleForGender.map((dose) {
                    final checked = _alreadyTakenDoseNumbers.contains(dose.doseNumber);
                    final takenDate = _alreadyTakenDoseDates[dose.doseNumber];
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: checked,
                      onChanged: (v) async {
                        if (v == true) {
                          // Bug fix: previously ticking this box silently
                          // saved TODAY's date even if the dose was given
                          // weeks/months ago on a paper card. Now asks for
                          // the actual date it was given.
                          final picked = await pickNepaliStyleDate(
                            context,
                            initialDate: _selectedDOB ?? DateTime.now(),
                            firstDate: _selectedDOB ?? DateTime.now().subtract(const Duration(days: 365 * 6)),
                            lastDate: DateTime.now(),
                          );
                          if (picked == null) return; // cancelled - leave unticked
                          setState(() {
                            _alreadyTakenDoseNumbers.add(dose.doseNumber);
                            _alreadyTakenDoseDates[dose.doseNumber] = picked;
                          });
                        } else {
                          setState(() {
                            _alreadyTakenDoseNumbers.remove(dose.doseNumber);
                            _alreadyTakenDoseDates.remove(dose.doseNumber);
                          });
                        }
                      },
                      title: Text('खोप नं. ${dose.doseNumber}: ${dose.ageLabel}', style: AppTextStyles.bodyBold),
                      subtitle: Text(
                        checked && takenDate != null
                            ? '${dose.vaccineName} • लगाइएको मिति: ${BsDateConverter.formatNepali(takenDate)}'
                            : dose.vaccineName,
                        style: AppTextStyles.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      activeColor: AppColors.successGreen,
                    );
                  }),
                  VGap(28),

                  PrimaryButton(
                    label: 'बच्चा दर्ता गर्नुहोस्',
                    isLoading: _isSaving,
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: _handleSave,
                  ),
                  VGap(12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
