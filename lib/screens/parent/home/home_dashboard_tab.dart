// ============================================================================
// FILE: home_dashboard_tab.dart
// PURPOSE: The main "Home" tab parents see after login. Shows:
//          1. Greeting header
//          2. Horizontal list of their children ("मेरा बच्चाहरू") + add button
//          3. A highlighted "next upcoming vaccine" reminder card (the
//             visual equivalent of the notification system described in
//             the proposal)
//          4. Quick action buttons (Map, Notifications, Feedback)
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/widgets/child_avatar_card.dart';
import '../../../models/vaccine_record_model.dart';
import '../child/add_child_screen.dart';
import '../schedule/schedule_tab.dart';
import '../map/map_tab.dart';
import '../notifications/notifications_screen.dart';
import '../feedback/feedback_screen.dart';

import '../../../core/widgets/responsive_gap.dart';
import '../../../core/utils/responsive.dart';
class HomeDashboardTab extends StatelessWidget {
  const HomeDashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    // `watch` here means this widget automatically rebuilds whenever
    // AppState calls notifyListeners() (e.g. after adding a child).
    final appState = context.watch<AppState>();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // ---------------- Header ----------------
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              decoration: const BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('नमस्ते 👋', style: AppTextStyles.body.copyWith(color: AppColors.white.withOpacity(0.85))),
                          VGap(2),
                          Text(appState.userName.isEmpty ? 'अभिभावक' : appState.userName,
                              style: AppTextStyles.h1.copyWith(color: AppColors.white, fontSize: Responsive.sp(22))),
                        ],
                      ),
                      // Notification bell with badge count of upcoming doses
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                            ),
                            icon: Icon(Icons.notifications_rounded, color: AppColors.white, size: Responsive.w(28)),
                          ),
                          if (appState.allUpcomingDoses.isNotEmpty)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                padding: EdgeInsets.all(Responsive.w(4)),
                                decoration: const BoxDecoration(color: AppColors.warmYellow, shape: BoxShape.circle),
                                child: Text(
                                  '${appState.allUpcomingDoses.length}',
                                  style: AppTextStyles.chip.copyWith(color: AppColors.primaryBlue, fontSize: Responsive.sp(10)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ---------------- My Children section ----------------
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.myChildren, style: AppTextStyles.h2),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AddChildScreen()),
                        ),
                        icon: Icon(Icons.add_circle_outline_rounded, size: Responsive.w(18)),
                        label: Text(AppStrings.addChild, style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue)),
                      ),
                    ],
                  ),
                  VGap(8),

                  // Horizontal scrollable row of child avatar cards.
                  // FIX: height pahile 112 thiyo - ChildAvatarCard ko
                  // content (avatar 52 + gap 8 + name line + gap 2 + age
                  // line + top/bottom padding 28) tyo height bhitra mildaina,
                  // tesaile "BOTTOM OVERFLOWED BY 12 PIXELS" aaudai thiyo.
                  // 124 le sabai content lai aaram sanga samauncha.
                  SizedBox(
                    height: Responsive.w(124),
                    child: appState.children.isEmpty
                        ? _EmptyChildrenPrompt()
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: appState.children.length,
                            itemBuilder: (context, index) {
                              final child = appState.children[index];
                              return ChildAvatarCard(
                                child: child,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => ScheduleTab(initialChildId: child.id)),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),

          // ---------------- Upcoming Vaccine reminder card(s) ----------------
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.upcomingVaccine, style: AppTextStyles.h2),
                  VGap(10),
                  if (appState.allUpcomingDoses.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(Responsive.w(20)),
                      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(Responsive.w(16)), border: Border.all(color: AppColors.divider)),
                      child: Center(child: Text(AppStrings.noUpcoming, style: AppTextStyles.body.copyWith(color: AppColors.textGrey))),
                    )
                  else
                    ...appState.allUpcomingDoses.map((entry) => _UpcomingDoseCard(
                          childName: entry.key.name,
                          record: entry.value,
                        )),
                ],
              ),
            ),
          ),

          // ---------------- Quick actions ----------------
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.quickActions, style: AppTextStyles.h2),
                  VGap(10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionTile(
                          icon: Icons.map_rounded,
                          label: AppStrings.nearbyHealthPost,
                          color: AppColors.skyBlue,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapTab())),
                        ),
                      ),
                      HGap(12),
                      Expanded(
                        child: _QuickActionTile(
                          icon: Icons.rate_review_rounded,
                          label: AppStrings.feedback,
                          color: AppColors.successGreen,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackScreen())),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Upcoming dose reminder card ----------------
class _UpcomingDoseCard extends StatelessWidget {
  final String childName;
  final VaccineRecordModel record;

  const _UpcomingDoseCard({required this.childName, required this.record});

  @override
  Widget build(BuildContext context) {
    final isOverdue = record.status == VaccineStatus.overdue;
    final color = isOverdue ? AppColors.nepaliRed : AppColors.skyBlue;
    final tint = isOverdue ? AppColors.redTint : AppColors.blueTint;

    return Container(
      margin: EdgeInsets.only(bottom: Responsive.w(10)),
      padding: EdgeInsets.all(Responsive.w(16)),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(Responsive.w(16)),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(Responsive.w(10)),
            decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(Icons.vaccines_rounded, color: color),
          ),
          HGap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$childName — ${record.doseInfo.vaccineName}', style: AppTextStyles.bodyBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                VGap(4),
                Text(
                  '${AppStrings.dueOn}: ${DateFormat('yyyy-MM-dd').format(record.scheduledDate)}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Quick action button tile ----------------
class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Responsive.w(16)),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: Responsive.w(18)),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(Responsive.w(16)), border: Border.all(color: AppColors.divider)),
        child: Column(
          children: [
            Icon(icon, color: color, size: Responsive.w(26)),
            VGap(8),
            Text(label, textAlign: TextAlign.center, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ---------------- Empty state when parent has no children added yet ----------------
class _EmptyChildrenPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddChildScreen())),
      borderRadius: BorderRadius.circular(Responsive.w(16)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(Responsive.w(16)),
          border: Border.all(color: AppColors.divider, style: BorderStyle.solid),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_circle_outline_rounded, color: AppColors.primaryBlue),
              HGap(8),
              Text(AppStrings.addChild, style: AppTextStyles.bodyBold.copyWith(color: AppColors.primaryBlue)),
            ],
          ),
        ),
      ),
    );
  }
}
