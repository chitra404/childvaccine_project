// ============================================================================
// FILE: register_screen.dart
// KAAM: Parent sign-up form ho (parents are the ONLY role that can self
//       register - health officer and admin accounts are created by an
//       admin from the Admin > Manage Users screen). Collects both Nepali
//       and English name (bilingual requirement) and a REAL email address
//       so password-reset actually works. After successful registration,
//       navigates straight to Add Child (a new account has no child yet).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validation_helper.dart';
import '../../core/utils/nepali_transliteration.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../parent/child/add_child_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nameEnController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _nameEnController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    // Bug 2: email and phone are each optional now, but at least one is
    // needed - phone alone isn't enough to log in without a real email,
    // and email alone isn't enough for SMS-based contact from a health post.
    if (_emailController.text.trim().isEmpty && _phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('इमेल वा फोन नम्बर मध्ये कम्तिमा एउटा हाल्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
      return;
    }
    setState(() => _isLoading = true);

    try {
      final user = await AuthService.registerParent(
        name: _nameController.text.trim(),
        nameEn: _nameEnController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;
      context.read<AppState>().setCurrentUser(user);
      await PushNotificationService.initialize(user);
      setState(() => _isLoading = false);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AddChildScreen(isFirstChild: true)),
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      String message = 'दर्ता गर्न सकिएन, फेरि प्रयास गर्नुहोस्';
      if (e.code == 'email-already-in-use') {
        message = 'यो इमेल पहिले नै दर्ता भएको छ';
      } else if (e.code == 'weak-password') {
        message = 'पासवर्ड धेरै कमजोर छ';
      } else if (e.code == 'invalid-email') {
        message = 'मान्य इमेल ठेगाना हाल्नुहोस्';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.nepaliRed),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('केही समस्या भयो, फेरि प्रयास गर्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.register)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.w(24)),
          child: ResponsiveContent(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.createAccount, style: AppTextStyles.h1),
                  VGap(6),
                  Text(
                    'खोप ट्र्याकिङ सुरु गर्न आफ्नो खाता बनाउनुहोस्',
                    style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                  ),
                  VGap(28),

                  // ---------------- Full Name (Nepali) ----------------
                  Text(AppStrings.fullName, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _nameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(hintText: 'जस्तै: सुनिता शर्मा'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'नाम आवश्यक छ' : null,
                  ),
                  VGap(16),

                  // ---------------- Full Name (English) - bilingual requirement ----------------
                  Text(AppStrings.fullNameEnglish, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _nameEnController,
                    decoration: const InputDecoration(hintText: 'e.g. Sunita Sharma'),
                    validator: ValidationHelper.validateName,
                  ),
                  VGap(16),

                  // ---------------- Email (optional if phone given - Bug 2) ----------------
                  Text('${AppStrings.emailAddress} (इमेल वा फोन मध्ये एउटा चाहिन्छ)', style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'name@example.com (वैकल्पिक)'),
                    validator: ValidationHelper.validateEmailOptional,
                  ),
                  VGap(16),

                  // ---------------- Phone (optional if email given - Bug 2) ----------------
                  Text(AppStrings.phoneNumber, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: const InputDecoration(hintText: 'e.g. 9841234567 (वैकल्पिक)', counterText: ''),
                    validator: ValidationHelper.validatePhoneNumberOptional,
                  ),
                  VGap(16),

                  // ---------------- Password ----------------
                  Text(AppStrings.password, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'At least 6 characters'),
                    validator: ValidationHelper.validatePassword,
                  ),
                  VGap(16),

                  // ---------------- Confirm Password ----------------
                  Text(AppStrings.confirmPassword, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'Re-enter your password'),
                    validator: (val) => ValidationHelper.validateConfirmPassword(val, _passwordController.text),
                  ),
                  VGap(32),

                  PrimaryButton(
                    label: AppStrings.createAccount,
                    isLoading: _isLoading,
                    onPressed: _handleRegister,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
