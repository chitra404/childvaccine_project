// ============================================================================
// FILE: broadcast_composer_screen.dart
// PURPOSE: Lets an Admin (choose: everyone, or one specific health post) or
//          a Health Officer (always targets their own health post's
//          parents) write and send a custom notification - e.g. "यो
//          बुधबार स्वास्थ्य चौकी बन्द हुनेछ". Shows up in-app immediately
//          for every matching parent, and goes out as a real push if the
//          Cloud Function in cloud_functions/ is deployed.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../core/services/broadcast_service.dart';
import '../../core/services/health_post_service.dart';
import '../../models/health_post_model.dart';
import '../../models/user_model.dart';
import '../../core/utils/nepali_transliteration.dart';

class BroadcastComposerScreen extends StatefulWidget {
  const BroadcastComposerScreen({super.key});

  @override
  State<BroadcastComposerScreen> createState() => _BroadcastComposerScreenState();
}

class _BroadcastComposerScreenState extends State<BroadcastComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  BroadcastTarget _target = BroadcastTarget.allParents;
  String? _selectedHealthPostId;
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    final appState = context.read<AppState>();
    final isOfficer = appState.userRole == UserRole.healthOfficer;
    final targetHealthPostId = isOfficer ? appState.currentUser?.healthPostId : _selectedHealthPostId;

    try {
      await BroadcastService.send(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        target: (isOfficer || _target == BroadcastTarget.healthPostParents) ? BroadcastTarget.healthPostParents : BroadcastTarget.allParents,
        healthPostId: targetHealthPostId,
        sentByName: appState.userName,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('सूचना पठाइयो'), backgroundColor: AppColors.successGreen),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('पठाउन सकिएन, फेरि प्रयास गर्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isOfficer = appState.userRole == UserRole.healthOfficer;

    return Scaffold(
      appBar: AppBar(title: const Text('सूचना पठाउनुहोस्')),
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
                    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(Responsive.w(12))),
                    child: Row(
                      children: [
                        Icon(Icons.campaign_rounded, color: AppColors.primaryBlue, size: Responsive.w(20)),
                        HGap(10),
                        Expanded(
                          child: Text(
                            'उदाहरण: "यो बुधबार स्वास्थ्य चौकी बन्द हुनेछ" वा "आइतबार विशेष खोप शिविर छ"',
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  VGap(20),

                  Text('शीर्षक', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _titleController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'जस्तै: खोप केन्द्र बन्द हुने सूचना'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'शीर्षक आवश्यक छ' : null,
                  ),
                  VGap(16),

                  Text('विवरण', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _bodyController,
                    maxLines: 4,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'पूरा जानकारी यहाँ लेख्नुहोस्...'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'विवरण आवश्यक छ' : null,
                  ),
                  VGap(16),

                  if (!isOfficer) ...[
                    Text('कसलाई पठाउने?', style: AppTextStyles.bodyBold),
                    VGap(8),
                    RadioListTile<BroadcastTarget>(
                      contentPadding: EdgeInsets.zero,
                      value: BroadcastTarget.allParents,
                      groupValue: _target,
                      title: const Text('सबै अभिभावकहरू'),
                      onChanged: (v) => setState(() => _target = v!),
                    ),
                    RadioListTile<BroadcastTarget>(
                      contentPadding: EdgeInsets.zero,
                      value: BroadcastTarget.healthPostParents,
                      groupValue: _target,
                      title: const Text('एक निश्चित खोप केन्द्रका अभिभावकहरू मात्र'),
                      onChanged: (v) => setState(() => _target = v!),
                    ),
                    if (_target == BroadcastTarget.healthPostParents) ...[
                      VGap(8),
                      StreamBuilder<List<HealthPostModel>>(
                        stream: HealthPostService.watchAllHealthPosts(),
                        builder: (context, snap) {
                          final posts = snap.data ?? [];
                          return DropdownButtonFormField<String>(
                            value: _selectedHealthPostId,
                            isExpanded: true,
                            decoration: const InputDecoration(hintText: 'खोप केन्द्र छान्नुहोस्'),
                            items: posts.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) => setState(() => _selectedHealthPostId = v),
                            validator: (v) => (_target == BroadcastTarget.healthPostParents && v == null) ? 'केन्द्र छान्नुहोस्' : null,
                          );
                        },
                      ),
                    ],
                    VGap(16),
                  ] else
                    Container(
                      padding: EdgeInsets.all(Responsive.w(12)),
                      decoration: BoxDecoration(color: AppColors.greenTint, borderRadius: BorderRadius.circular(Responsive.w(10))),
                      child: Text(
                        'यो सूचना तपाईंको खोप केन्द्रका अभिभावकहरूलाई मात्र जानेछ।',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  VGap(28),

                  PrimaryButton(label: 'सूचना पठाउनुहोस्', isLoading: _isSending, icon: Icons.send_rounded, onPressed: _send),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
