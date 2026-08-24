// ============================================================================
// FILE: children_list_screen.dart
// PURPOSE: Full list of a parent's children with their key info, a way to
//          view details, remove a child added by mistake, and jump to
//          Add Child for another one. This is what "मेरा बच्चाहरू (My
//          Children)" on the Profile tab now opens - previously that
//          option did nothing when tapped.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/bs_date_converter.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../models/child_model.dart';
import 'add_child_screen.dart';
import '../../shared/register_detail_view_screen.dart';

class ChildrenListScreen extends StatelessWidget {
  const ChildrenListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(title: const Text('मेरा बच्चाहरू')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddChildScreen())),
        backgroundColor: AppColors.primaryBlue,
        icon: const Icon(Icons.add_rounded),
        label: const Text('थप्नुहोस्'),
      ),
      body: SafeArea(
        child: appState.children.isEmpty
            ? Center(child: Text('अहिलेसम्म कुनै बच्चा थपिएको छैन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)))
            : ListView(
                padding: EdgeInsets.all(Responsive.w(20)),
                children: [
                  ResponsiveContent(
                    child: Column(
                      children: appState.children.map((child) => _ChildCard(child: child)).toList(),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  final ChildModel child;
  const _ChildCard({required this.child});

  void _showDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.all(Responsive.w(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(child.name, style: AppTextStyles.h2),
            if (child.nameEn.isNotEmpty) Text(child.nameEn, style: AppTextStyles.caption),
            VGap(16),
            if (child.childCode.isNotEmpty) _row('खोप ID', child.childCode),
            _row('जन्म मिति (वि.सं.)', BsDateConverter.formatNepali(child.dateOfBirth)),
            _row('लिङ्ग', child.gender == 'female' ? 'बालिका' : 'बालक'),
            _row('सम्पर्क', child.parentContact),
            _row('ठेगाना', child.address),
            _row('खोप केन्द्र', child.healthPostId ?? '-'),
            VGap(20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterDetailViewScreen(child: child)));
                },
                icon: const Icon(Icons.description_outlined, color: AppColors.primaryBlue),
                label: const Text('पूर्ण खोप रेकर्ड हेर्नुहोस्', style: TextStyle(color: AppColors.primaryBlue)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryBlue)),
              ),
            ),
            VGap(10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _confirmDelete(context);
                },
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.nepaliRed),
                label: const Text('बच्चा हटाउनुहोस्', style: TextStyle(color: AppColors.nepaliRed)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.nepaliRed)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.caption)),
          Expanded(child: Text(value, style: AppTextStyles.bodyBold, textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('बच्चा हटाउने?'),
        content: Text('${child.name} को सबै खोप रेकर्ड पनि हट्नेछ। यो फिर्ता गर्न सकिँदैन।', style: AppTextStyles.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द गर्नुहोस्')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
            onPressed: () {
              context.read<AppState>().deleteChild(child.id);
              Navigator.pop(dialogContext);
            },
            child: const Text('हटाउनुहोस्'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isGirl = child.gender == 'female';
    return InkWell(
      onTap: () => _showDetail(context),
      borderRadius: BorderRadius.circular(Responsive.w(14)),
      child: Container(
        margin: EdgeInsets.only(bottom: Responsive.w(12)),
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
                  Text(child.ageLabelNepali, style: AppTextStyles.caption),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textGrey),
          ],
        ),
      ),
    );
  }
}
