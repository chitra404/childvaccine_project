// ============================================================================
// FILE: officer_children_tab.dart
// PURPOSE: Lists every child assigned to the officer's own health post, with
//          a search box. Tapping a child opens their full schedule where the
//          officer can mark a dose taken (verified) or skipped (with reason).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../models/child_model.dart';
import 'officer_child_detail_screen.dart';
import '../../shared/staff_add_child_screen.dart';
import '../../shared/search_child_by_code_screen.dart';

class OfficerChildrenTab extends StatefulWidget {
  const OfficerChildrenTab({super.key});

  @override
  State<OfficerChildrenTab> createState() => _OfficerChildrenTabState();
}

class _OfficerChildrenTabState extends State<OfficerChildrenTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final results = appState.searchChildren(_query);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: ResponsiveContent(
          maxWidth: 700,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('बच्चाहरू खोज्नुहोस्', style: AppTextStyles.h2)),
                  IconButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchChildByCodeScreen())),
                    icon: const Icon(Icons.badge_outlined, color: AppColors.primaryBlue),
                    tooltip: 'ID द्वारा खोज्नुहोस् (अर्को केन्द्रको बच्चा पनि)',
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      final healthPostId = context.read<AppState>().currentUser?.healthPostId;
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => StaffAddChildScreen(fixedHealthPostId: healthPostId)),
                      );
                    },
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('दर्ता'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
                  ),
                ],
              ),
              VGap(14),
              TextField(
                decoration: InputDecoration(
                  hintText: 'नाम वा UID हाल्नुहोस्...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(Responsive.w(12)), borderSide: BorderSide.none),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              VGap(16),
              Expanded(
                child: results.isEmpty
                    ? Center(child: Text('कुनै बच्चा फेला परेन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)))
                    : ListView.separated(
                        itemCount: results.length,
                        separatorBuilder: (_, __) => VGap(10),
                        itemBuilder: (context, index) {
                          final child = results[index];
                          return _ChildRow(child: child);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChildRow extends StatelessWidget {
  final ChildModel child;
  const _ChildRow({required this.child});

  @override
  Widget build(BuildContext context) {
    final isGirl = child.gender == 'female';
    return InkWell(
      borderRadius: BorderRadius.circular(Responsive.w(14)),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OfficerChildDetailScreen(child: child)),
      ),
      child: Container(
        padding: EdgeInsets.all(Responsive.w(14)),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(14)),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: Responsive.w(22),
              backgroundColor: isGirl ? AppColors.softRed.withOpacity(0.15) : AppColors.skyBlue.withOpacity(0.15),
              child: Text(
                child.name.isNotEmpty ? child.name[0].toUpperCase() : '?',
                style: AppTextStyles.h3.copyWith(color: isGirl ? AppColors.nepaliRed : AppColors.primaryBlue),
              ),
            ),
            HGap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(child.name, style: AppTextStyles.bodyBold),
                  if (child.nameEn.isNotEmpty) Text(child.nameEn, style: AppTextStyles.caption),
                  VGap(2),
                  Text(child.ageLabelNepali, style: AppTextStyles.caption),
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
