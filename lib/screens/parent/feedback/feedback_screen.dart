// ============================================================================
// FILE: feedback_screen.dart
// KAAM: Vaccine lagaepachi side-effect report garne optional form ho.
//       Client ko requirement: "feedback section cha, tara fill garna
//       compulsory chaina". Tesaile yaha kunai field required mark
//       gareko chaina. Submit garda Firestore ma save huncha (specific
//       child/dose sanga linked, yedi tyo context available cha bhane),
//       ani Skip garda khali pop matra huncha.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';

class FeedbackScreen extends StatefulWidget {
  // Yedi feedback specific child/dose sanga link garna ho bhane yo dui
  // parameter pass garincha (jastai schedule_tab.dart bata aaune bela).
  // Yedi null cha bhane (jastai Home screen ko quick action bata aayeko),
  // feedback general note ko rup ma save huncha, child link bina.
  final String? childId;
  final int? doseIndex;

  const FeedbackScreen({super.key, this.childId, this.doseIndex});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  // Kun symptom chip select vayeko cha bhanne track garne. Set use
  // gareko le toggle on/off simple add/remove le matra huncha.
  final Set<String> _selectedSymptoms = {};
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  final List<String> _symptomOptions = [
    AppStrings.fever,
    AppStrings.swelling,
    AppStrings.rash,
    AppStrings.cryingExcess,
    AppStrings.noSymptom,
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _toggleSymptom(String symptom) {
    setState(() {
      // "कुनै लक्षण देखिएन" (no symptom) select garda baki sabai clear
      // huncha, kina ki yo dui options ekai choti select garna milne
      // kura hoina (mutually exclusive).
      if (symptom == AppStrings.noSymptom) {
        _selectedSymptoms.clear();
        _selectedSymptoms.add(symptom);
      } else {
        _selectedSymptoms.remove(AppStrings.noSymptom);
        if (_selectedSymptoms.contains(symptom)) {
          _selectedSymptoms.remove(symptom);
        } else {
          _selectedSymptoms.add(symptom);
        }
      }
    });
  }

  // Feedback Firestore ma save garne function. childId cha bhane
  // children/{childId}/feedback collection ma save huncha (specific
  // dose sanga linked), nabhane standalone "general_feedback" collection
  // ma save huncha.
  Future<void> _handleSubmit() async {
    setState(() => _isSubmitting = true);

    final feedbackData = {
      'symptoms': _selectedSymptoms.toList(),
      'notes': _notesController.text.trim(),
      'doseIndex': widget.doseIndex,
      'submittedAt': FieldValue.serverTimestamp(),
    };

    try {
      if (widget.childId != null) {
        // Specific child/dose sanga linked feedback - subcollection ma save.
        await FirebaseFirestore.instance
            .collection('children')
            .doc(widget.childId)
            .collection('feedback')
            .add(feedbackData);
      } else {
        // General feedback - kunai specific child sanga link nabhayeko.
        await FirebaseFirestore.instance.collection('general_feedback').add(feedbackData);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback submitted, thank you!'), backgroundColor: AppColors.successGreen),
      );
      Navigator.pop(context);
    } catch (e) {
      // Internet nabhayeko bela feedback save huna sakdaina - feedback
      // optional cha tesaile critical error hoina, just sano warning matra.
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit - check your internet'), backgroundColor: AppColors.nepaliRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.feedbackTitle)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.w(20)),
          child: ResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Yo step optional cha bhanne kura top ma nai clearly bhanne.
                Container(
                  padding: EdgeInsets.all(Responsive.w(12)),
                  decoration: BoxDecoration(
                    color: AppColors.blueTint,
                    borderRadius: BorderRadius.circular(Responsive.w(10)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.skyBlue, size: Responsive.w(18)),
                      HGap(8),
                      Expanded(
                        child: Text(AppStrings.feedbackSubtitle, style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue)),
                      ),
                    ],
                  ),
                ),
                VGap(24),

                Text(AppStrings.sideEffectQuestion, style: AppTextStyles.h3),
                VGap(4),
                Text(AppStrings.selectSymptoms, style: AppTextStyles.caption),
                VGap(14),

                // ---------------- Symptom chips (multi-select) ----------------
                Wrap(
                  spacing: Responsive.w(10),
                  runSpacing: Responsive.w(10),
                  children: _symptomOptions.map((symptom) {
                    final selected = _selectedSymptoms.contains(symptom);
                    return InkWell(
                      onTap: () => _toggleSymptom(symptom),
                      borderRadius: BorderRadius.circular(Responsive.w(20)),
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: Responsive.w(16), vertical: Responsive.w(10)),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primaryBlue : AppColors.white,
                          borderRadius: BorderRadius.circular(Responsive.w(20)),
                          border: Border.all(color: selected ? AppColors.primaryBlue : AppColors.divider),
                        ),
                        child: Text(
                          symptom,
                          style: AppTextStyles.body.copyWith(
                            color: selected ? AppColors.white : AppColors.textDark,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                VGap(28),

                Text(AppStrings.additionalNotes, style: AppTextStyles.h3),
                VGap(10),
                TextField(
                  controller: _notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Fever started 6 hours after the vaccine...',
                  ),
                ),
                VGap(32),

                PrimaryButton(
                  label: AppStrings.submitFeedback,
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _handleSubmit,
                ),
                VGap(12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(AppStrings.skipFeedback, style: AppTextStyles.bodyBold.copyWith(color: AppColors.textGrey)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
