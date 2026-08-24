// ============================================================================
// FILE: child_avatar_card.dart
// PURPOSE: Reusable small card showing a child's photo/initial, name, age,
//          and gender icon. Used on Home screen's "मेरा बच्चाहरू" horizontal
//          list, and inside Add Child confirmation.
// ============================================================================

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/child_model.dart';
import '../utils/responsive.dart';
import 'responsive_gap.dart';

class ChildAvatarCard extends StatelessWidget {
  final ChildModel child;
  final VoidCallback onTap;
  final bool isSelected;

  const ChildAvatarCard({
    super.key,
    required this.child,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isGirl = child.gender == 'female';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: Responsive.w(92),
        margin: EdgeInsets.only(right: Responsive.w(12)),
        padding: EdgeInsets.symmetric(vertical: Responsive.w(14), horizontal: Responsive.w(8)),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.blueTint : AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(16)),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.divider,
            width: isSelected ? 1.6 : 1, // border thickness intentionally NOT scaled - stays crisp at all sizes
          ),
        ),
        child: Column(
          children: [
            // Circular avatar - shows initial letter since we don't have
            // real uploaded photos in this UI-only build.
            CircleAvatar(
              radius: Responsive.w(26),
              backgroundColor: isGirl
                  ? AppColors.softRed.withOpacity(0.15)
                  : AppColors.skyBlue.withOpacity(0.15),
              child: Text(
                child.name.isNotEmpty ? child.name[0].toUpperCase() : '?',
                style: AppTextStyles.h2.copyWith(
                  color: isGirl ? AppColors.nepaliRed : AppColors.primaryBlue,
                ),
              ),
            ),
            VGap(8),
            Text(
              child.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyBold.copyWith(fontSize: Responsive.sp(13)),
            ),
            VGap(2),
            Text(child.ageLabelNepali, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
