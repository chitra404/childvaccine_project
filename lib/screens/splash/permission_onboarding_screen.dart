// ============================================================================
// FILE: permission_onboarding_screen.dart
// PURPOSE: Shown exactly ONCE, the very first time the app is opened
//          (tracked via HiveService.hasSeenPermissionOnboarding), asking
//          for Location and Notification permission together with a plain
//          explanation of why each is needed - instead of the OS permission
//          popup appearing unexpectedly later when the person taps the Map
//          tab or a notification arrives.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/hive_service.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../auth/role_select_screen.dart';

class PermissionOnboardingScreen extends StatefulWidget {
  const PermissionOnboardingScreen({super.key});

  @override
  State<PermissionOnboardingScreen> createState() => _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState extends State<PermissionOnboardingScreen> {
  bool _isRequesting = false;

  Future<void> _requestBothAndContinue() async {
    setState(() => _isRequesting = true);

    // ---- Location permission ----
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          await Geolocator.requestPermission();
        }
      }
    } catch (_) {
      // Some devices/emulators don't have location services - continue
      // regardless, the Map screen itself will ask again if needed.
    }

    // ---- Notification permission ----
    try {
      await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {
      // Continue even if this fails - PushNotificationService retries
      // permission checks later too.
    }

    await HiveService.markPermissionOnboardingSeen();

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RoleSelectScreen()));
  }

  Future<void> _skip() async {
    await HiveService.markPermissionOnboardingSeen();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const RoleSelectScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(Responsive.w(24)),
          child: ResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('सुरु गर्नुअघि...', style: AppTextStyles.h1),
                VGap(8),
                Text('यी दुई अनुमति दिनुभयो भने एप राम्रोसँग काम गर्छ:', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
                VGap(32),

                _PermissionCard(
                  icon: Icons.location_on_rounded,
                  color: AppColors.primaryBlue,
                  title: 'लोकेसन (Location)',
                  description: 'नजिकको खोप केन्द्र पत्ता लगाउन र नक्सामा देखाउन आवश्यक छ।',
                ),
                VGap(16),
                _PermissionCard(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.warmYellow,
                  title: 'सूचना (Notifications)',
                  description: 'खोपको मिति नजिक आउँदा र स्वास्थ्य केन्द्रबाट आउने जरुरी जानकारीको लागि आवश्यक छ।',
                ),
                VGap(36),

                PrimaryButton(
                  label: 'अनुमति दिनुहोस् र जारी राख्नुहोस्',
                  isLoading: _isRequesting,
                  onPressed: _requestBothAndContinue,
                ),
                VGap(12),
                Center(
                  child: TextButton(
                    onPressed: _isRequesting ? null : _skip,
                    child: Text('पछि गर्छु', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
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

class _PermissionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _PermissionCard({required this.icon, required this.color, required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(Responsive.w(16)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(Responsive.w(16)),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(Responsive.w(12)),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(Responsive.w(12))),
            child: Icon(icon, color: color, size: Responsive.w(26)),
          ),
          HGap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyBold),
                VGap(4),
                Text(description, style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
