// ============================================================================
// FILE: admin_dashboard_tab.dart
// PURPOSE: Admin's landing tab - system-wide counts (health posts, health
//          officers, parents, children) pulled live from Firestore, PLUS a
//          quick "register a child" shortcut. On WEB specifically, this
//          also shows richer data visualization (a role-distribution donut
//          chart and a per-health-post bar chart) - the mobile layout stays
//          the simple stat-card grid. Same color palette on both, per the
//          request "color theme same but web needs a bit more data
//          visualisation, should be optimal".
// ============================================================================

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_state.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/widgets/simple_bar_chart.dart';
import '../../../core/widgets/simple_donut_chart.dart';
import '../../../models/health_post_model.dart';
import '../../../core/services/health_post_service.dart';
import '../../shared/staff_add_child_screen.dart';
import '../../shared/search_child_by_code_screen.dart';
import '../../shared/broadcast_composer_screen.dart';
import '../../../core/services/due_today_reminder_service.dart';
import '../../shared/csv_import_screen.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  bool _isSendingReminders = false;

  Future<void> _pickHealthPostThenImportCsv() async {
    final posts = await HealthPostService.watchAllHealthPosts().first;
    if (!mounted) return;
    if (posts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('पहिले स्वास्थ्य केन्द्र थप्नुहोस्')));
      return;
    }
    final selected = await showDialog<HealthPostModel>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('कुन स्वास्थ्य केन्द्रको लागि आयात गर्ने?'),
        children: posts
            .map((p) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialogContext, p),
                  child: Text(p.fullLocationLabel.isEmpty ? p.name : '${p.name} - ${p.fullLocationLabel}'),
                ))
            .toList(),
      ),
    );
    if (selected == null || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => CsvImportScreen(healthPostId: selected.id)));
  }

  Future<void> _handleRemindDueToday(AppState appState) async {
    setState(() => _isSendingReminders = true);
    try {
      // Bug fix (admin side had no "remind due today" button at all):
      // admin never has children pre-loaded (see AppState.setCurrentUser),
      // so pull everyone nationwide on demand right before sending.
      await appState.loadAllChildrenForAdmin();
      final scheduleMap = {for (final c in appState.children) c: appState.scheduleFor(c.id)};
      final result = await DueTodayReminderService.remindDueToday(scheduleMap);
      if (!mounted) return;
      String msg;
      if (result.childrenDueToday == 0) {
        msg = 'आज कुनै पनि बच्चाको खोप तोकिएको छैन।';
      } else {
        msg = '${result.parentsNotified} जना अभिभावकलाई सूचना पठाइयो (${result.childrenDueToday} बच्चा आज ड्यु, सबै स्वास्थ्य केन्द्र मिलाएर)।';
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
    final firestore = FirebaseFirestore.instance;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: ResponsiveContent(
          maxWidth: 900,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('नमस्ते, ${appState.userName.isEmpty ? "एडमिन" : appState.userName}', style: AppTextStyles.h2),
                        VGap(4),
                        Text('प्रणाली सिंहावलोकन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const StaffAddChildScreen(fixedHealthPostId: null)),
                        ),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('बच्चा दर्ता'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed),
                      ),
                      VGap(8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SearchChildByCodeScreen()),
                        ),
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text('ID खोज'),
                      ),
                      VGap(8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const BroadcastComposerScreen()),
                        ),
                        icon: const Icon(Icons.campaign_rounded, size: 18),
                        label: const Text('सूचना पठाउ'),
                      ),
                      VGap(8),
                      OutlinedButton.icon(
                        onPressed: _pickHealthPostThenImportCsv,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('CSV आयात'),
                      ),
                      VGap(8),
                      ElevatedButton.icon(
                        onPressed: _isSendingReminders ? null : () => _handleRemindDueToday(appState),
                        icon: _isSendingReminders
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.notifications_active_rounded, size: 18, color: Colors.white),
                        label: const Text('आज ड्यु सूचना'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed, foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
              VGap(20),
              GridView.count(
                crossAxisCount: kIsWeb ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: Responsive.w(12),
                crossAxisSpacing: Responsive.w(12),
                childAspectRatio: 1.5,
                children: [
                  _CountCard(
                    stream: firestore.collection('healthPosts').snapshots(),
                    label: 'स्वास्थ्य चौकीहरू',
                    icon: Icons.local_hospital_rounded,
                    color: AppColors.primaryBlue,
                  ),
                  _CountCard(
                    stream: firestore.collection('users').where('role', isEqualTo: 'healthOfficer').snapshots(),
                    label: 'स्वास्थ्यकर्मीहरू',
                    icon: Icons.medical_services_rounded,
                    color: AppColors.successGreen,
                  ),
                  _CountCard(
                    stream: firestore.collection('users').where('role', isEqualTo: 'parent').snapshots(),
                    label: 'अभिभावकहरू',
                    icon: Icons.family_restroom_rounded,
                    color: AppColors.skyBlue,
                  ),
                  _CountCard(
                    stream: firestore.collection('children').snapshots(),
                    label: 'कुल बच्चाहरू',
                    icon: Icons.child_care_rounded,
                    color: AppColors.warmYellow,
                  ),
                ],
              ),

              // ---------------- WEB-ONLY: richer data visualization ----------------
              if (kIsWeb) ...[
                VGap(24),
                Text('विस्तृत तथ्याङ्क (Web)', style: AppTextStyles.h3),
                VGap(12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 700;
                    final donut = _RoleDonut(firestore: firestore);
                    final bar = _HealthPostBarChart(firestore: firestore);
                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: donut),
                          HGap(16),
                          Expanded(child: bar),
                        ],
                      );
                    }
                    return Column(children: [donut, VGap(16), bar]);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleDonut extends StatelessWidget {
  final FirebaseFirestore firestore;
  const _RoleDonut({required this.firestore});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<QuerySnapshot>>(
      future: Future.wait([
        firestore.collection('users').where('role', isEqualTo: 'parent').get(),
        firestore.collection('users').where('role', isEqualTo: 'healthOfficer').get(),
        firestore.collection('users').where('role', isEqualTo: 'admin').get(),
      ]),
      builder: (context, snap) {
        final parents = snap.data?[0].docs.length ?? 0;
        final officers = snap.data?[1].docs.length ?? 0;
        final admins = snap.data?[2].docs.length ?? 0;
        return SimpleDonutChart(
          title: 'भूमिका अनुसार खाताहरू',
          slices: [
            DonutSlice(label: 'अभिभावक', value: parents, color: AppColors.skyBlue),
            DonutSlice(label: 'स्वास्थ्यकर्मी', value: officers, color: AppColors.successGreen),
            DonutSlice(label: 'एडमिन', value: admins, color: AppColors.nepaliRed),
          ],
        );
      },
    );
  }
}

class _HealthPostBarChart extends StatelessWidget {
  final FirebaseFirestore firestore;
  const _HealthPostBarChart({required this.firestore});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<HealthPostModel>>(
      stream: HealthPostService.watchAllHealthPosts(),
      builder: (context, postSnap) {
        final posts = postSnap.data ?? [];
        return FutureBuilder<QuerySnapshot>(
          future: firestore.collection('children').get(),
          builder: (context, childSnap) {
            final counts = <String, int>{for (final p in posts) p.name: 0};
            if (childSnap.hasData) {
              for (final doc in childSnap.data!.docs) {
                final healthPostId = (doc.data() as Map<String, dynamic>)['healthPostId'] as String?;
                final post = posts.where((p) => p.id == healthPostId).toList();
                if (post.isNotEmpty) counts[post.first.name] = (counts[post.first.name] ?? 0) + 1;
              }
            }
            final entries = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            return SimpleBarChart(
              title: 'केन्द्र अनुसार बच्चाहरू',
              entries: entries.take(6).toList(),
              barColor: AppColors.primaryBlue,
            );
          },
        );
      },
    );
  }
}

class _CountCard extends StatelessWidget {
  final Stream<QuerySnapshot> stream;
  final String label;
  final IconData icon;
  final Color color;

  const _CountCard({required this.stream, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snap) {
        final count = snap.hasData ? snap.data!.docs.length : null;
        return Container(
          padding: EdgeInsets.all(Responsive.w(14)),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(Responsive.w(16)),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: Responsive.w(24)),
              const Spacer(),
              Text(count == null ? '...' : '$count', style: AppTextStyles.numberLarge.copyWith(color: color)),
              Text(label, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        );
      },
    );
  }
}
