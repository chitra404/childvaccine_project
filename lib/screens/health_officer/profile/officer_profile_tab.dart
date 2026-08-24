// ============================================================================
// FILE: officer_profile_tab.dart
// PURPOSE: Health Officer's own profile - name, email, assigned health post,
//          and logout. Logout calls AppState.logout() which also signs the
//          Firebase Auth session out and routes back to Role Selection.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/services/auth_service.dart';
import '../../auth/role_select_screen.dart';

class OfficerProfileTab extends StatelessWidget {
  const OfficerProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.currentUser;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: ResponsiveContent(
          maxWidth: 600,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: Responsive.w(40),
                      backgroundColor: AppColors.successGreen.withOpacity(0.15),
                      child: Text(
                        (user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : 'S',
                        style: AppTextStyles.h1.copyWith(color: AppColors.successGreen),
                      ),
                    ),
                    VGap(12),
                    Text(user?.name ?? 'स्वास्थ्यकर्मी', style: AppTextStyles.h2),
                    Text(user?.email ?? '', style: AppTextStyles.caption),
                  ],
                ),
              ),
              VGap(28),
              _InfoRow(label: 'खोप केन्द्र ID', value: user?.healthPostId ?? '-'),
              _InfoRow(label: 'फोन', value: user?.phone ?? '-'),
              VGap(24),
              Text('सेटिङ', style: AppTextStyles.h3),
              VGap(10),
              _SettingsTile(
                icon: Icons.lock_reset_rounded,
                label: 'पासवर्ड परिवर्तन गर्नुहोस्',
                subtitle: 'रिसेट लिङ्क तपाईंको इमेलमा पठाइनेछ',
                onTap: () async {
                  if (user?.email == null) return;
                  await AuthService.sendPasswordResetEmail(user!.email);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${user.email} मा रिसेट लिङ्क पठाइयो'), backgroundColor: AppColors.successGreen),
                    );
                  }
                },
              ),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                label: 'एप जानकारी',
                subtitle: 'Child Vaccination Tracker · v1.0',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'Child Vaccination Tracker',
                  applicationVersion: '1.0.0',
                ),
              ),
              VGap(14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await appState.logout();
                    if (context.mounted) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
                        (route) => false,
                      );
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, color: AppColors.nepaliRed),
                  label: const Text('लग-आउट', style: TextStyle(color: AppColors.nepaliRed)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.nepaliRed)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: Text(value, style: AppTextStyles.bodyBold, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({required this.icon, required this.label, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Responsive.w(12)),
      child: Container(
        margin: EdgeInsets.only(bottom: Responsive.w(10)),
        padding: EdgeInsets.all(Responsive.w(14)),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(12)),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.successGreen, size: Responsive.w(22)),
            HGap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.bodyBold),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: Responsive.w(14), color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}
