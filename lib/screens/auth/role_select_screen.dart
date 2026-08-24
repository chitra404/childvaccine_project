// ============================================================================
// FILE: role_select_screen.dart
// KAAM: Yo screen le user lai "Parent ho, Health Officer ho, ki Admin ho?"
//       sodcha - splash screen pachi sabse pahile yehi screen aaucha. The
//       tapped role only decides which LoginScreen copy/theme is shown -
//       the ACTUAL role used for routing always comes from the Firestore
//       profile fetched after successful login (see AuthService.login),
//       so tapping the wrong card can't grant the wrong access level.
// ============================================================================

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../models/user_model.dart';
import 'login_screen.dart';

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: Responsive.w(24), vertical: Responsive.w(20)),
          child: ResponsiveContent(
            child: Column(
              children: [
                VGap(16),
                Container(
                  width: Responsive.w(100),
                  height: Responsive.w(100),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryBlue, AppColors.primaryBlue.withOpacity(0.75)],
                    ),
                    borderRadius: BorderRadius.circular(Responsive.w(26)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withOpacity(0.25),
                        blurRadius: Responsive.w(20),
                        offset: Offset(0, Responsive.w(8)),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.shield_rounded, size: Responsive.w(58), color: AppColors.white),
                      Icon(Icons.child_care_rounded, size: Responsive.w(28), color: AppColors.primaryBlue),
                      Positioned(
                        bottom: Responsive.w(16),
                        child: Icon(Icons.favorite_rounded, size: Responsive.w(14), color: AppColors.nepaliRed),
                      ),
                    ],
                  ),
                ),
                VGap(18),
                Text(AppStrings.appName, style: AppTextStyles.h1, textAlign: TextAlign.center),
                VGap(6),
                Text(
                  AppStrings.appTagline,
                  style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                  textAlign: TextAlign.center,
                ),
                VGap(30),

                _RoleCard(
                  title: AppStrings.parentUser,
                  subtitle: 'बच्चाको खोप ट्र्याक गर्नुहोस् र सूचना पाउनुहोस्',
                  icon: Icons.family_restroom_rounded,
                  color: AppColors.primaryBlue,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: UserRole.parent)),
                  ),
                ),
                VGap(14),

                _RoleCard(
                  title: AppStrings.healthOfficerRole,
                  subtitle: 'खोप केन्द्रको इन्भेन्टरी र बच्चाहरूको खोप अवस्था अपडेट गर्नुहोस्',
                  icon: Icons.local_hospital_rounded,
                  color: AppColors.successGreen,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: UserRole.healthOfficer)),
                  ),
                ),
                VGap(14),

                _RoleCard(
                  title: AppStrings.adminRole,
                  subtitle: 'स्वास्थ्य चौकी, स्वास्थ्यकर्मी र प्रयोगकर्ता व्यवस्थापन गर्नुहोस्',
                  icon: Icons.admin_panel_settings_rounded,
                  color: AppColors.nepaliRed,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: UserRole.admin)),
                  ),
                ),
                VGap(20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Responsive.w(18)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(Responsive.w(18)),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(18)),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.06), blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(Responsive.w(14)),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(Responsive.w(14))),
              child: Icon(icon, color: color, size: Responsive.w(28)),
            ),
            HGap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.h3),
                  VGap(4),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: Responsive.w(16), color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}
