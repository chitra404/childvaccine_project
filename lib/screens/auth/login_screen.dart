// ============================================================================
// FILE: login_screen.dart
// KAAM: Email + password sanga login garne screen ho (Firebase Auth, real
//       email - required for password-reset emails to actually work).
//       Login success bhayepachi Firestore bata REAL role fetch garcha ani
//       Parent / Health Officer / Admin home ma navigate garcha - the role
//       tapped on the previous screen only picks the theme/copy shown here.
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
import '../../core/services/auth_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../models/user_model.dart';
import '../parent/home/parent_home_screen.dart';
import '../health_officer/home/health_officer_home_screen.dart';
import '../admin/home/admin_home_screen.dart';
import 'register_screen.dart';
import 'password_reset_screen.dart';

class LoginScreen extends StatefulWidget {
  final UserRole role; // which card was tapped - decides copy/theme only

  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // Bug 2: parents may have registered with only a phone number, in
      // which case their real Firebase Auth email is an internal
      // placeholder they never saw. If what was typed looks like a phone
      // (not an email), resolve it to that stored account's actual email
      // first - a plain Firestore lookup, no billing needed.
      var loginEmail = _emailController.text.trim();
      if (widget.role == UserRole.parent && !loginEmail.contains('@')) {
        final matched = await AuthService.findParentByEmailOrPhone(phone: loginEmail);
        if (matched == null) {
          setState(() => _isLoading = false);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('यो फोन नम्बरको खाता फेला परेन'), backgroundColor: AppColors.nepaliRed),
          );
          return;
        }
        loginEmail = matched.email;
      }

      final user = await AuthService.login(
        email: loginEmail,
        password: _passwordController.text,
      );

      // FIX: previously, a parent account entered on the Admin card (or
      // any other mismatched combination) would silently succeed and just
      // get routed to their REAL home screen with no explanation - which
      // looked like "a normal user can log in from the admin screen".
      // Now the tapped card must match the account's actual role, or we
      // reject it with a clear message instead of a silent redirect.
      if (user.role != widget.role) {
        await AuthService.logout();
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('यो खाता "${_roleLabel()}" होइन। सही ट्याब छान्नुहोस्।'),
            backgroundColor: AppColors.nepaliRed,
          ),
        );
        return;
      }

      if (!mounted) return;
      context.read<AppState>().setCurrentUser(user);
      await PushNotificationService.initialize(user);
      setState(() => _isLoading = false);

      Widget destination;
      switch (user.role) {
        case UserRole.admin:
          destination = const AdminHomeScreen();
          break;
        case UserRole.healthOfficer:
          destination = const HealthOfficerHomeScreen();
          break;
        case UserRole.parent:
          destination = const ParentHomeScreen();
          break;
      }

      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => destination));
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      String message = 'लग-इन गर्न सकिएन, फेरि प्रयास गर्नुहोस्';
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        // Firebase itself doesn't tell us WHICH of email/password was
        // wrong (merged for security reasons since ~2024), so a combined
        // message is the honest one - this is the exact wording requested.
        message = 'लगइन विवरण मिलेन। कृपया पुनः प्रयास गर्नुहोस्।';
      } else if (e.code == 'account-disabled') {
        message = 'यो खाता निष्क्रिय गरिएको छ, एडमिनलाई सम्पर्क गर्नुहोस्';
      } else if (e.code == 'profile-missing') {
        message = 'प्रोफाइल फेला परेन, एडमिनलाई सम्पर्क गर्नुहोस्';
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

  String _roleLabel() {
    switch (widget.role) {
      case UserRole.admin:
        return AppStrings.adminRole;
      case UserRole.healthOfficer:
        return AppStrings.healthOfficerRole;
      case UserRole.parent:
        return AppStrings.parentUser;
    }
  }

  Color _themeColor() {
    switch (widget.role) {
      case UserRole.admin:
        return AppColors.nepaliRed;
      case UserRole.healthOfficer:
        return AppColors.successGreen;
      case UserRole.parent:
        return AppColors.primaryBlue;
    }
  }

  IconData _roleIcon() {
    switch (widget.role) {
      case UserRole.admin:
        return Icons.admin_panel_settings_rounded;
      case UserRole.healthOfficer:
        return Icons.local_hospital_rounded;
      case UserRole.parent:
        return Icons.family_restroom_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = _themeColor();
    final isParent = widget.role == UserRole.parent;

    return Scaffold(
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
                  VGap(20),
                  Icon(_roleIcon(), size: Responsive.w(44), color: themeColor),
                  VGap(16),
                  Text(AppStrings.login, style: AppTextStyles.h1),
                  VGap(6),
                  Text(_roleLabel(), style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
                  VGap(32),

                  Text(isParent ? '${AppStrings.emailAddress} वा फोन नम्बर' : AppStrings.emailAddress, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: isParent ? TextInputType.text : TextInputType.emailAddress,
                    decoration: InputDecoration(hintText: isParent ? 'name@example.com वा 98XXXXXXXX' : 'name@example.com'),
                    validator: isParent
                        ? (v) => (v == null || v.trim().isEmpty) ? 'इमेल वा फोन नम्बर आवश्यक छ' : null
                        : ValidationHelper.validateEmail,
                  ),
                  VGap(16),

                  Text(AppStrings.password, style: AppTextStyles.bodyBold),
                  VGap(8),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: 'Enter your password',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.textGrey,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: ValidationHelper.validatePassword,
                  ),
                  VGap(10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PasswordResetScreen()),
                      ),
                      child: Text(AppStrings.forgotPassword, style: AppTextStyles.bodyBold.copyWith(color: themeColor)),
                    ),
                  ),
                  VGap(22),

                  PrimaryButton(
                    label: AppStrings.login,
                    isLoading: _isLoading,
                    color: themeColor,
                    onPressed: _handleLogin,
                  ),

                  VGap(20),
                  if (isParent)
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                            children: [
                              TextSpan(text: '${AppStrings.dontHaveAccount} '),
                              TextSpan(
                                text: AppStrings.createAccount,
                                style: AppTextStyles.bodyBold.copyWith(color: AppColors.primaryBlue),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Center(
                      child: Text(
                        'यो खाता एडमिनद्वारा मात्र बनाइन्छ।',
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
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
