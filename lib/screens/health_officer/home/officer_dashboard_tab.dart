// ============================================================================
// FILE: officer_dashboard_tab.dart
// PURPOSE: Health Officer's landing tab - quick stats about their assigned
//          health post: how many children are registered there, how many
//          doses are due/overdue today, and a shortcut to Inventory/Children.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../models/vaccine_record_model.dart';
import '../../../models/health_post_model.dart';
import '../../../core/services/health_post_service.dart';
import '../../../core/services/due_today_reminder_service.dart';
import '../../shared/csv_import_screen.dart';
import '../../shared/broadcast_composer_screen.dart';

class OfficerDashboardTab extends StatefulWidget {
  const OfficerDashboardTab({super.key});

  @override
  State<OfficerDashboardTab> createState() => _OfficerDashboardTabState();
}

class _OfficerDashboardTabState extends State<OfficerDashboardTab> {
  bool _isSendingReminders = false;

  Future<void> _handleRemindDueToday(AppState appState) async {
    setState(() => _isSendingReminders = true);
    try {
      final scheduleMap = {for (final c in appState.children) c: appState.scheduleFor(c.id)};
      final result = await DueTodayReminderService.remindDueToday(scheduleMap);
      if (!mounted) return;
      String msg;
      if (result.childrenDueToday == 0) {
        msg = 'आज कुनै पनि बच्चाको खोप तोकिएको छैन।';
      } else {
        msg = '${result.parentsNotified} जना अभिभावकलाई सूचना पठाइयो (${result.childrenDueToday} बच्चा आज ड्यु)।';
        if (result.parentsMissingToken > 0) msg += ' ${result.parentsMissingToken} जनाको फोनमा एप खोलिएको छैन।';
        if (result.parentsMissingAccount > 0) msg += ' ${result.parentsMissingAccount} बच्चाको अभिभावक खाता छैन।';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('सूचना पठाउन सकिएन, फेरि प्रयास गर्नुहोस्'), backgroundColor: AppColors.nepaliRed),
      );
    } finally {
      if (mounted) setState(() => _isSendingReminders = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.currentUser;

    int dueToday = 0;
    int overdue = 0;
    for (final child in appState.children) {
      for (final record in appState.scheduleFor(child.id)) {
        if (record.status == VaccineStatus.dueSoon) dueToday++;
        if (record.status == VaccineStatus.overdue) overdue++;
      }
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: ResponsiveContent(
          maxWidth: 700,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('नमस्ते, ${user?.name ?? "स्वास्थ्यकर्मी"}', style: AppTextStyles.h2),
              VGap(4),
              if (user?.healthPostId != null)
                FutureBuilder<HealthPostModel?>(
                  future: HealthPostService.getHealthPost(user!.healthPostId!),
                  builder: (context, snap) {
                    final post = snap.data;
                    return Text(
                      post != null ? '${post.name} (${post.id})' : 'खोप केन्द्र लोड हुँदैछ...',
                      style: AppTextStyles.body.copyWith(color: AppColors.textGrey),
                    );
                  },
                ),
              VGap(24),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'दर्ता भएका बच्चाहरू',
                      value: '${appState.children.length}',
                      color: AppColors.primaryBlue,
                      icon: Icons.child_care_rounded,
                    ),
                  ),
                  HGap(12),
                  Expanded(
                    child: _StatCard(
                      label: 'आज/छिट्टै आउने',
                      value: '$dueToday',
                      color: AppColors.warmYellow,
                      icon: Icons.event_available_rounded,
                    ),
                  ),
                ],
              ),
              VGap(12),
              _StatCard(
                label: 'म्याद नाघेका खोपहरू',
                value: '$overdue',
                color: AppColors.nepaliRed,
                icon: Icons.warning_amber_rounded,
                fullWidth: true,
              ),
              VGap(24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSendingReminders ? null : () => _handleRemindDueToday(appState),
                  icon: _isSendingReminders
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.notifications_active_rounded, color: Colors.white),
                  label: Text(_isSendingReminders ? 'पठाउँदै...' : 'आज ड्यु भएका अभिभावकलाई सूचना पठाउनुहोस्'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed, foregroundColor: Colors.white),
                ),
              ),
              VGap(12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BroadcastComposerScreen())),
                  icon: const Icon(Icons.campaign_rounded, color: AppColors.primaryBlue),
                  label: const Text('अभिभावकहरूलाई सूचना पठाउनुहोस्'),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryBlue)),
                ),
              ),
              VGap(12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: user?.healthPostId == null
                      ? null
                      : () => Navigator.push(context, MaterialPageRoute(builder: (_) => CsvImportScreen(healthPostId: user!.healthPostId!))),
                  icon: const Icon(Icons.upload_file_rounded, color: AppColors.primaryBlue),
                  label: const Text('पुरानो रजिस्टर CSV बाट ल्याउनुहोस्'),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryBlue)),
                ),
              ),
              VGap(16),
              if (appState.isOffline)
                Container(
                  padding: EdgeInsets.all(Responsive.w(12)),
                  decoration: BoxDecoration(
                    color: AppColors.yellowTint,
                    borderRadius: BorderRadius.circular(Responsive.w(10)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off_rounded, color: AppColors.warmYellow, size: Responsive.w(20)),
                      HGap(8),
                      Expanded(child: Text('इन्टरनेट छैन - स्थानीय डाटा देखाइँदैछ', style: AppTextStyles.caption)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool fullWidth;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: EdgeInsets.all(Responsive.w(16)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(Responsive.w(16)),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(Responsive.w(10)),
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(Responsive.w(12))),
            child: Icon(icon, color: color, size: Responsive.w(22)),
          ),
          HGap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: AppTextStyles.numberLarge.copyWith(color: color, fontSize: Responsive.sp(22))),
                Text(label, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
