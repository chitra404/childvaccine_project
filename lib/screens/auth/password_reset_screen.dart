// ============================================================================
// FILE: password_reset_screen.dart
// PURPOSE: Sends a real Firebase Auth password-reset email. Works for ALL
//          three roles since every account (parent, health officer, admin)
//          now uses a genuine email address rather than a fake phone-based
//          one, so Firebase can actually deliver the reset link.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validation_helper.dart';
import '../../core/services/auth_service.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await AuthService.sendPasswordResetEmail(_emailController.text.trim());
      setState(() {
        _isLoading = false;
        _sent = true;
      });
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      String message = 'लिङ्क पठाउन सकिएन, फेरि प्रयास गर्नुहोस्';
      if (e.code == 'user-not-found') message = 'यो इमेलको खाता फेला परेन';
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
      appBar: AppBar(title: Text(AppStrings.resetPassword)),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.w(24)),
          child: ResponsiveContent(
            child: _sent ? _buildSentState() : _buildFormState(),
          ),
        ),
      ),
    );
  }

  Widget _buildFormState() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_reset_rounded, size: Responsive.w(44), color: AppColors.primaryBlue),
          VGap(16),
          Text(AppStrings.resetPassword, style: AppTextStyles.h1),
          VGap(6),
          Text(
            'आफ्नो दर्ता गरिएको इमेल ठेगाना हाल्नुहोस्, हामी त्यहाँ रिसेट लिङ्क पठाउनेछौं।',
            style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
          ),
          VGap(28),
          Text(AppStrings.emailAddress, style: AppTextStyles.bodyBold),
          VGap(8),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(hintText: 'name@example.com'),
            validator: ValidationHelper.validateEmail,
          ),
          VGap(28),
          PrimaryButton(label: AppStrings.sendResetLink, isLoading: _isLoading, onPressed: _handleSend),
        ],
      ),
    );
  }

  Widget _buildSentState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        VGap(30),
        Icon(Icons.mark_email_read_rounded, size: Responsive.w(64), color: AppColors.successGreen),
        VGap(20),
        Text(AppStrings.checkEmailForReset, style: AppTextStyles.body, textAlign: TextAlign.center),
        VGap(28),
        PrimaryButton(label: 'फर्कनुहोस्', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}
