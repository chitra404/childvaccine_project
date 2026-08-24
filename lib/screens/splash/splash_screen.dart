// ============================================================================
// FILE: splash_screen.dart
// PURPOSE: First screen shown when app opens. Displays logo + app name,
//          then checks whether a Firebase Auth session already exists
//          (the person logged in before and never logged out). If yes,
//          fetches their Firestore profile and routes straight to their
//          role's home screen. If no session, goes to Role Selection.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/hive_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/push_notification_service.dart';
import '../auth/role_select_screen.dart';
import 'permission_onboarding_screen.dart';
import '../parent/home/parent_home_screen.dart';
import '../health_officer/home/health_officer_home_screen.dart';
import '../admin/home/admin_home_screen.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../models/user_model.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Small delay purely for the splash branding to be visible - not a
    // blocking dependency for the auth check itself.
    await Future.delayed(const Duration(milliseconds: 900));

    // FIRST-EVER LAUNCH: ask for location + notification permission
    // together, once, before anything else. Every launch after this one
    // skips straight past it.
    final seenOnboarding = await HiveService.hasSeenPermissionOnboarding();
    if (!seenOnboarding) {
      _goTo(const PermissionOnboardingScreen());
      return;
    }

    final firebaseUser = AuthService.currentUser;
    if (firebaseUser == null) {
      _goTo(const RoleSelectScreen());
      return;
    }

    try {
      final profile = await AuthService.fetchProfile(firebaseUser.uid);
      if (profile == null || !profile.isActive) {
        await AuthService.logout();
        _goTo(const RoleSelectScreen());
        return;
      }

      if (!mounted) return;
      context.read<AppState>().setCurrentUser(profile);
      await PushNotificationService.initialize(profile);

      switch (profile.role) {
        case UserRole.admin:
          _goTo(const AdminHomeScreen());
          break;
        case UserRole.healthOfficer:
          _goTo(const HealthOfficerHomeScreen());
          break;
        case UserRole.parent:
          _goTo(const ParentHomeScreen());
          break;
      }
    } catch (e) {
      // Offline or Firestore unreachable on cold start - fall back to
      // role selection rather than getting stuck on the splash forever.
      _goTo(const RoleSelectScreen());
    }
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlue,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: Responsive.w(110),
              height: Responsive.w(110),
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.skyBlue.withOpacity(0.4),
                    blurRadius: Responsive.w(24),
                    spreadRadius: Responsive.w(4),
                  ),
                ],
              ),
              child: Icon(Icons.shield_moon_rounded, size: Responsive.w(56), color: AppColors.primaryBlue),
            ),
            VGap(24),
            Text(
              AppStrings.appName,
              style: AppTextStyles.h1.copyWith(color: AppColors.white, fontSize: Responsive.sp(24)),
            ),
            VGap(8),
            Text(
              AppStrings.appTagline,
              style: AppTextStyles.body.copyWith(color: AppColors.white.withOpacity(0.85)),
              textAlign: TextAlign.center,
            ),
            VGap(50),
            SizedBox(
              width: Responsive.w(28),
              height: Responsive.w(28),
              child: const CircularProgressIndicator(color: AppColors.warmYellow, strokeWidth: 3),
            ),
          ],
        ),
      ),
    );
  }
}
