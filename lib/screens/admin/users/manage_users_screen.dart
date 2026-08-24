// ============================================================================
// FILE: manage_users_screen.dart
// PURPOSE: Admin screen to view/manage ALL account types - Parent (Normal
//          User), Health Officer, and Admin - in one place. Admin can also
//          create any of the three account types directly from here (useful
//          when helping a parent register in person at a health post, not
//          just via self-registration on their own phone). Every account,
//          regardless of role, has an activate/deactivate toggle. Uses
//          AuthService.adminCreateAccount, which creates the new Firebase
//          Auth user via a SECONDARY app instance so the admin's own
//          session stays logged in.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validation_helper.dart';
import '../../../core/utils/nepali_transliteration.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/health_post_service.dart';
import '../../../models/user_model.dart';
import '../../../models/health_post_model.dart';

class ManageUsersScreen extends StatefulWidget {
  final bool embedded;
  const ManageUsersScreen({super.key, this.embedded = false});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(Responsive.w(20)).copyWith(bottom: 0),
            child: ResponsiveContent(
              maxWidth: 700,
              child: Row(
                children: [
                  Expanded(child: Text('प्रयोगकर्ता व्यवस्थापन', style: AppTextStyles.h2)),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateDialog(context),
                    icon: const Icon(Icons.person_add_rounded),
                    label: const Text('खाता बनाउनुहोस्'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
                  ),
                ],
              ),
            ),
          ),
          VGap(10),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: AppColors.nepaliRed,
            unselectedLabelColor: AppColors.textGrey,
            indicatorColor: AppColors.nepaliRed,
            tabs: const [
              Tab(text: 'सामान्य प्रयोगकर्ता'),
              Tab(text: 'स्वास्थ्यकर्मी'),
              Tab(text: 'एडमिन'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _UserList(role: UserRole.parent),
                _UserList(role: UserRole.healthOfficer),
                _UserList(role: UserRole.admin),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.embedded) return body;
    return Scaffold(backgroundColor: AppColors.offWhite, appBar: AppBar(title: const Text('प्रयोगकर्ता व्यवस्थापन')), body: body);
  }

  void _showCreateDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final nameEnController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();
    UserRole selectedRole = UserRole.parent;
    String? selectedHealthPostId;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('नयाँ खाता बनाउनुहोस्'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<UserRole>(
                    value: selectedRole,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'भूमिका (Role)'),
                    items: const [
                      DropdownMenuItem(value: UserRole.parent, child: Text('सामान्य प्रयोगकर्ता (Parent)')),
                      DropdownMenuItem(value: UserRole.healthOfficer, child: Text('स्वास्थ्यकर्मी')),
                      DropdownMenuItem(value: UserRole.admin, child: Text('एडमिन')),
                    ],
                    onChanged: (v) => setDialogState(() => selectedRole = v!),
                  ),
                  VGap(10),
                  TextFormField(
                    controller: nameController,
                    inputFormatters: [NepaliTransliterationFormatter()],
                    decoration: const InputDecoration(labelText: 'नाम (नेपाली)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'आवश्यक छ' : null,
                  ),
                  TextFormField(
                    controller: nameEnController,
                    decoration: const InputDecoration(labelText: 'Name (English)'),
                    validator: ValidationHelper.validateName,
                  ),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'इमेल'),
                    validator: ValidationHelper.validateEmail,
                  ),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'फोन'),
                    validator: ValidationHelper.validatePhoneNumber,
                  ),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'अस्थायी पासवर्ड'),
                    validator: ValidationHelper.validatePassword,
                  ),
                  if (selectedRole == UserRole.healthOfficer) ...[
                    VGap(10),
                    StreamBuilder<List<HealthPostModel>>(
                      stream: HealthPostService.watchAllHealthPosts(),
                      builder: (context, snap) {
                        final posts = snap.data ?? [];
                        return DropdownButtonFormField<String>(
                          value: selectedHealthPostId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'खोप केन्द्र तोक्नुहोस्'),
                          items: posts.map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.id})', overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) => setDialogState(() => selectedHealthPostId = v),
                          validator: (v) => v == null ? 'केन्द्र छान्नुहोस्' : null,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द गर्नुहोस्')),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      final adminUid = context.read<AppState>().currentUser?.uid ?? '';
                      try {
                        await AuthService.adminCreateAccount(
                          name: nameController.text.trim(),
                          nameEn: nameEnController.text.trim(),
                          email: emailController.text.trim(),
                          phone: phoneController.text.trim(),
                          password: passwordController.text,
                          role: selectedRole,
                          healthPostId: selectedRole == UserRole.healthOfficer ? selectedHealthPostId : null,
                          createdByAdminUid: adminUid,
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      } on FirebaseAuthException catch (e) {
                        setDialogState(() => isSaving = false);
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(content: Text(e.message ?? 'खाता बनाउन सकिएन')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('खाता बनाउनुहोस्'),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserList extends StatelessWidget {
  final UserRole role;
  const _UserList({required this.role});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserModel>>(
      stream: AuthService.watchUsersByRole(role),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final users = snap.data!;
        if (users.isEmpty) {
          return Center(child: Text('कुनै खाता छैन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)));
        }
        return ListView.separated(
          padding: EdgeInsets.all(Responsive.w(20)),
          itemCount: users.length,
          separatorBuilder: (_, __) => VGap(10),
          itemBuilder: (context, index) {
            final user = users[index];
            return Container(
              padding: EdgeInsets.all(Responsive.w(14)),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(Responsive.w(14)),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: AppTextStyles.bodyBold),
                        Text(user.email, style: AppTextStyles.caption),
                        if (user.healthPostId != null) Text('केन्द्र: ${user.healthPostId}', style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue)),
                        Text(
                          user.isActive ? 'सक्रिय' : 'निष्क्रिय गरिएको',
                          style: AppTextStyles.caption.copyWith(color: user.isActive ? AppColors.successGreen : AppColors.nepaliRed),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: user.isActive,
                    activeColor: AppColors.successGreen,
                    onChanged: (v) => AuthService.setUserActive(user.uid, v),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
