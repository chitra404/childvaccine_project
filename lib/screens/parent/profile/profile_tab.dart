// ============================================================================
// FILE: profile_tab.dart
// PURPOSE: Simple profile screen showing the logged-in parent's info, with
//          options to edit profile, change language, and log out. Logout
//          calls AppState.logout() and routes back to the Role Selection
//          screen, restarting the auth flow.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/validation_helper.dart';
import '../../../core/services/auth_service.dart';
import '../../auth/role_select_screen.dart';
import '../child/children_list_screen.dart';

import '../../../core/widgets/responsive_gap.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/nepali_transliteration.dart';
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _showEditProfileDialog(BuildContext context) {
    final appState = context.read<AppState>();
    final user = appState.currentUser;
    final nameController = TextEditingController(text: user?.name ?? '');
    final nameEnController = TextEditingController(text: user?.nameEn ?? '');
    final phoneController = TextEditingController(text: user?.phone ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.editProfile),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                inputFormatters: [NepaliTransliterationFormatter()],
                decoration: const InputDecoration(labelText: 'नाम (नेपाली) - k टाइप गर्दा क लेखिन्छ'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
              ),
              TextFormField(
                controller: nameEnController,
                decoration: const InputDecoration(labelText: 'Name (English)'),
                validator: ValidationHelper.validateName,
              ),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'फोन'),
                validator: ValidationHelper.validatePhoneNumber,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द गर्नुहोस्')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await appState.updateProfile(
                name: nameController.text.trim(),
                nameEn: nameEnController.text.trim(),
                phone: phoneController.text.trim(),
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('सेव गर्नुहोस्'),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final appState = context.read<AppState>();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.language),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<bool>(
              value: false,
              groupValue: appState.preferEnglishDisplay,
              title: const Text('नेपाली नाम पहिले देखाउनुहोस्'),
              onChanged: (v) {
                appState.setPreferEnglishDisplay(false);
                Navigator.pop(dialogContext);
              },
            ),
            RadioListTile<bool>(
              value: true,
              groupValue: appState.preferEnglishDisplay,
              title: const Text('Show English name first'),
              onChanged: (v) {
                appState.setPreferEnglishDisplay(true);
                Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.myProfile)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(Responsive.w(20)),
          children: [
            // ---------------- Profile header ----------------
            Container(
              padding: EdgeInsets.all(Responsive.w(20)),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(Responsive.w(18)),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: Responsive.w(38),
                    backgroundColor: AppColors.blueTint,
                    child: Text(
                      appState.userName.isNotEmpty ? appState.userName[0].toUpperCase() : 'P',
                      style: AppTextStyles.h1.copyWith(color: AppColors.primaryBlue),
                    ),
                  ),
                  VGap(12),
                  Text(appState.userName.isEmpty ? 'अभिभावक' : appState.userName, style: AppTextStyles.h2),
                  VGap(4),
                  Text(AppStrings.parentUser, style: AppTextStyles.caption),
                ],
              ),
            ),
            VGap(20),

            _ProfileOption(icon: Icons.edit_rounded, label: AppStrings.editProfile, onTap: () => _showEditProfileDialog(context)),
            _ProfileOption(
              icon: Icons.language_rounded,
              label: AppStrings.language,
              trailing: appState.preferEnglishDisplay ? 'English' : 'नेपाली',
              onTap: () => _showLanguageDialog(context),
            ),
            _ProfileOption(
              icon: Icons.family_restroom_rounded,
              label: AppStrings.myChildren,
              trailing: '${appState.children.length}',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChildrenListScreen())),
            ),
            _ProfileOption(
              icon: Icons.lock_reset_rounded,
              label: 'पासवर्ड परिवर्तन गर्नुहोस्',
              onTap: () async {
                final currentUser = appState.currentUser;
                final email = currentUser?.email;
                if (email == null) return;
                // Bug 2: an account created from a phone-only entry has no
                // real inbox behind it - sending a reset link there would
                // silently vanish. Tell the parent plainly instead.
                if (currentUser != null && !currentUser.hasRealEmail) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('तपाईंको खातामा इमेल राखिएको छैन - पासवर्ड परिवर्तन गर्न नजिकको स्वास्थ्य चौकीमा सम्पर्क गर्नुहोस्')),
                  );
                  return;
                }
                await AuthService.sendPasswordResetEmail(email);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$email मा रिसेट लिङ्क पठाइयो'), backgroundColor: AppColors.successGreen),
                  );
                }
              },
            ),
            _ProfileOption(
              icon: Icons.logout_rounded,
              label: AppStrings.logout,
              color: AppColors.nepaliRed,
              onTap: () {
                appState.logout();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
                  (route) => false, // clears the whole navigation stack so back button can't return to a logged-out home
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final Color? color;
  final VoidCallback onTap;

  const _ProfileOption({required this.icon, required this.label, required this.onTap, this.trailing, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textDark;
    return Container(
      margin: EdgeInsets.only(bottom: Responsive.w(10)),
      child: ListTile(
        onTap: onTap,
        tileColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Responsive.w(14)), side: BorderSide(color: AppColors.divider)),
        leading: Icon(icon, color: c),
        title: Text(label, style: AppTextStyles.bodyBold.copyWith(color: c)),
        trailing: trailing != null
            ? Text(trailing!, style: AppTextStyles.caption)
            : const Icon(Icons.chevron_right_rounded, color: AppColors.textGrey),
      ),
    );
  }
}
