// ============================================================================
// FILE: add_child_screen.dart
// KAAM: Yo screen le naya child ko detail (bilingual naam, DOB, gender,
//       contact, address, assigned health post) form bata lera Firestore ma
//       save garcha, ani Hive ma pani local copy rakhcha offline ko lagi.
//       DOB (date of birth) save garera betta AppState.addChild() le pura
//       vaccine schedule auto-generate garcha. Child is linked to the
//       logged-in parent via parentId, and to a chosen vaccination center
//       via healthPostId (used by that center's Health Officer to see this
//       child in their list, and by the Map screen for directions).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validation_helper.dart';
import '../../../core/utils/nepali_styled_date_picker.dart';
import '../../../core/utils/bs_date_converter.dart';
import '../../../core/utils/nepali_transliteration.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/services/health_post_service.dart';
import '../../../core/constants/nepal_geography.dart';
import '../../../core/constants/vaccine_schedule_data.dart';
import '../../../models/child_model.dart';
import '../../../models/health_post_model.dart';
import '../home/parent_home_screen.dart';

class AddChildScreen extends StatefulWidget {
  // Yedi register pachi sidha aayeko ho bhane (isFirstChild = true), tyo
  // bela back button dekhaune jarurat chaina kina ki naya account ma
  // pahile child nai hudaina, home screen ma jane matra option huncha.
  final bool isFirstChild;

  const AddChildScreen({super.key, this.isFirstChild = false});

  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nameEnController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();

  // Bug 3: cascading address picker state (province -> district -> ward)
  // used only to filter the health-post dropdown below - not saved onto
  // the child directly (the child's actual address stays in _addressController).
  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedMunicipality;
  int? _selectedWard;

  DateTime? _selectedDOB;
  String _gender = 'male';
  String? _selectedHealthPostId;
  bool _isSaving = false;

  // Bug fix: previously there was no way to record where the child was
  // born. 'home' or 'hospital' - if hospital, name is required.
  String _birthPlace = 'home';
  final _birthHospitalNameController = TextEditingController();

  // Bug fix: parent's own Add Child form had no way to record doses the
  // child already received before this app was used (e.g. a child born
  // a year ago whose earlier vaccines were tracked on a paper card only).
  // Mirrors the same tick + real-date-entry flow already on the staff/
  // officer walk-in registration screen, so a parent isn't forced to see
  // every past dose show up as "overdue" for a child that was actually
  // already vaccinated on time.
  final Set<String> _alreadyTakenDoseNumbers = {};
  final Map<String, DateTime> _alreadyTakenDoseDates = {};

  @override
  void dispose() {
    _nameController.dispose();
    _nameEnController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _birthHospitalNameController.dispose();
    super.dispose();
  }

  // FIX: previously used Flutter's built-in ENGLISH date picker
  // (showDatePicker). Now uses a Nepali-language picker (Devanagari digits
  // + Nepali month names) - see nepali_styled_date_picker.dart for why the
  // underlying calendar math stays Gregorian (accuracy reasons explained
  // in that file's header comment). Future date select garna paidaina
  // (child abhi born vaisako), ani 12 barsa bhanda purano pani allow
  // gardaina kina ki HPV vaccine bahek sabai schedule tyo umer samma matra cha.
  Future<void> _pickDOB() async {
    final now = DateTime.now();
    final picked = await pickNepaliStyleDate(
      context,
      initialDate: DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(now.year - 12),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _selectedDOB = picked);
    }
  }

  // Yo main save function ho. Form validate garera, DOB check garera,
  // Firestore ma save garera, ani offline bhayo bhane Hive ma fallback
  // garcha. Sabai try-catch ma cha taaki internet nabhayeko bela app
  // crash nahos, baru friendly error dekhaos.
  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDOB == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date of birth')),
      );
      return;
    }
    if (_birthPlace == 'hospital' && _birthHospitalNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('अस्पतालको नाम लेख्नुहोस्')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final parentId = context.read<AppState>().currentUser?.uid ?? '';

    final child = ChildModel(
      // Firestore document ID ma special character haru chalna sakdaina,
      // tesaile timestamp use garera unique ID banaune simple tarika ho.
      id: 'CHD${DateTime.now().millisecondsSinceEpoch}',
      childCode: ChildModel.generateChildCode(),
      name: _nameController.text.trim(),
      nameEn: _nameEnController.text.trim(),
      gender: _gender,
      dateOfBirth: _selectedDOB!,
      parentContact: _contactController.text.trim(),
      address: _addressController.text.trim(),
      parentId: parentId,
      healthPostId: _selectedHealthPostId,
      birthPlace: _birthPlace,
      birthHospitalName: _birthPlace == 'hospital' ? _birthHospitalNameController.text.trim() : null,
    );

    try {
      // Bug fix: same as staff screen - map ticked dose numbers to their
      // index in THIS child's gender-filtered schedule, carrying over the
      // real date each was actually given (not "today").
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

      // Yo ek line le child Firestore ma save garcha + Hive ma offline
      // copy pani rakhcha (AppState.addChild() bhitra dual-save logic cha).
      await context.read<AppState>().addChild(
            child,
            alreadyTakenDoseIndexes: alreadyTakenIndexes,
            alreadyTakenDoseDates: alreadyTakenDates,
          );

      if (!mounted) return;
      setState(() => _isSaving = false);

      await _showChildCodeDialog(child);
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ParentHomeScreen()),
      );
    } catch (e) {
      // Internet nabhayeko ya Firestore error aayeko bela, data Hive ma
      // already save vaisakeko huncha (offline-first design), tesaile
      // user lai pura crash dekhaune sasto, just sano warning matra.
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saved offline - will sync when internet is back'),
          backgroundColor: AppColors.warmYellow,
        ),
      );
      // Offline bhaye pani navigate garne kina ki data Hive ma cha already.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ParentHomeScreen()),
      );
    }
  }

  Future<void> _showChildCodeDialog(ChildModel child) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('बच्चा दर्ता भयो!'),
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
            Text(
              'यो ID नम्बर लेखी राख्नुहोस् - कुनै पनि खोप केन्द्रमा गएर खोप लगाउँदा यो ID दिनुहोस्, त्यसले तपाईंको बच्चालाई छिटो फेला पार्न मद्दत गर्छ।',
              style: AppTextStyles.caption,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('बुझें'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.addChild)),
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
                  // Yo banner le DOB kina important cha bhanne kura
                  // simple bhasama explain garcha - defense ma pani
                  // yehi line use garna sakincha.
                  Container(
                    padding: EdgeInsets.all(Responsive.w(14)),
                    decoration: BoxDecoration(
                      color: AppColors.yellowTint,
                      borderRadius: BorderRadius.circular(Responsive.w(12)),
                      border: Border.all(color: AppColors.warmYellow.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: AppColors.warmYellow, size: Responsive.w(22)),
                        HGap(10),
                        Expanded(
                          child: Text(
                            'जन्म मितिको आधारमा खोप तालिका स्वचालित रूपमा बन्नेछ',
                            style: AppTextStyles.caption.copyWith(color: AppColors.textDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  VGap(24),

                  // ---------------- Child Name (Nepali) ----------------
                  Text(AppStrings.childName, style: AppTextStyles.bodyBold),
                  VGap(4),
                  Text('English letters type गर्नुहोस् - नेपालीमा देखिनेछ (जस्तै: Aditya -> अदित्य)', style: AppTextStyles.caption),
                  VGap(8),
                  TextFormField(
                    controller: _nameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'जस्तै: आदित्य शर्मा'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'नाम आवश्यक छ' : null,
                  ),
                  VGap(16),

                  // ---------------- Child Name (English) - bilingual requirement ----------------
                  Text(AppStrings.childNameEnglish, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _nameEnController,
                    decoration: const InputDecoration(hintText: 'e.g. Aditya Sharma'),
                    validator: ValidationHelper.validateName,
                  ),
                  VGap(16),

                  // ---------------- Date of Birth picker ----------------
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
                            style: AppTextStyles.body.copyWith(
                              color: _selectedDOB == null ? AppColors.textGrey.withOpacity(0.6) : AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VGap(16),

                  // ---------------- Gender selector ----------------
                  Text(AppStrings.gender, style: AppTextStyles.bodyBold),
                  VGap(8),
                  Row(
                    children: [
                      Expanded(
                        child: _GenderOption(
                          label: AppStrings.male,
                          icon: Icons.boy_rounded,
                          selected: _gender == 'male',
                          color: AppColors.skyBlue,
                          onTap: () => setState(() => _gender = 'male'),
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: _GenderOption(
                          label: AppStrings.female,
                          icon: Icons.girl_rounded,
                          selected: _gender == 'female',
                          color: AppColors.nepaliRed,
                          onTap: () => setState(() => _gender = 'female'),
                        ),
                      ),
                    ],
                  ),
                  VGap(16),

                  // ---------------- Parent Contact (number validation, proper regex check) ----------------
                  Text(AppStrings.parentContact, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      hintText: 'e.g. 9841234567',
                      counterText: '', // maxLength ko niche aune counter text hide garne
                    ),
                    validator: ValidationHelper.validatePhoneNumber,
                  ),
                  VGap(16),

                  // ---------------- Address ----------------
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

                  // ---------------- Address area picker (Bug 3, fixed) ----------------
                  // प्रदेश -> जिल्ला -> नगरपालिका/गाउँपालिका -> वार्ड छानेपछि
                  // तल स्वास्थ्य केन्द्रको dropdown ले त्यही ठाउँका केन्द्र
                  // मात्र देखाउँछ।
                  //
                  // Bug fix: the municipality dropdown was MISSING entirely
                  // before (only province/district/ward existed), so
                  // choosing a municipality could never actually narrow
                  // anything. Now it's here, and its OPTIONS are built live
                  // from the municipality names already saved on real health
                  // posts in Firestore for the selected district - not a
                  // hardcoded list (Nepal has 753 municipalities/VDCs and
                  // hardcoding all of them accurately isn't something to
                  // fake), so it only ever offers choices that actually
                  // exist in the data.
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

                  // ---------------- Health Post (municipality filter lives here, driven by real data) ----------------
                  Text('खोप केन्द्र (Health Post)', style: AppTextStyles.bodyBold),
                  VGap(8),
                  StreamBuilder<List<HealthPostModel>>(
                    stream: HealthPostService.watchAllHealthPosts(),
                    builder: (context, snap) {
                      final allPosts = snap.data ?? [];

                      // Posts in the selected district only (used to build
                      // the municipality dropdown's real options).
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
                            decoration: const InputDecoration(hintText: 'नजिकको खोप केन्द्र छान्नुहोस्'),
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
                  VGap(28),

                  // ---------------- Tick already-taken doses (Bug fix) ----------------
                  Text('पहिले नै लगाइसकेको खोप (भए मात्र) छान्नुहोस्', style: AppTextStyles.bodyBold),
                  VGap(4),
                  Text(
                    'यदि बच्चाले पहिले नै केही खोप लगाइसकेको छ भने (जस्तै अर्को स्वास्थ्य चौकीमा वा जन्मेको दिन नै), यहाँ छान्नुहोस् - हरेक छानिएको खोपको लागि साँच्चिकै लगाइएको मिति सोधिनेछ, आजको मिति आफै सेभ हुँदैन।',
                    style: AppTextStyles.caption,
                  ),
                  VGap(10),
                  ...VaccineScheduleData.scheduleFor(_gender).map((dose) {
                    final checked = _alreadyTakenDoseNumbers.contains(dose.doseNumber);
                    final takenDate = _alreadyTakenDoseDates[dose.doseNumber];
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: checked,
                      onChanged: (v) async {
                        if (v == true) {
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
                  VGap(32),

                  PrimaryButton(
                    label: AppStrings.saveChild,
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

// Yo sano widget gender choose garna ko lagi ho - card jastai dekhincha,
// click garda highlight huncha. Yo file bhitra matra use huncha tesaile
// private (_GenderOption) rakheko.
class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Responsive.w(12)),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: Responsive.w(14)),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.12) : AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(12)),
          border: Border.all(color: selected ? color : AppColors.divider, width: selected ? 1.6 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : AppColors.textGrey, size: Responsive.w(24)),
            VGap(6),
            Text(label, style: AppTextStyles.bodyBold.copyWith(color: selected ? color : AppColors.textGrey)),
          ],
        ),
      ),
    );
  }
}
