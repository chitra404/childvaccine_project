// ============================================================================
// FILE: reports_screen.dart
// PURPOSE: Full admin analytics dashboard, computed from REAL Firestore data
//          (see analytics_service.dart) - replaces the old basic "children
//          per health post" list with:
//            - 6 KPI summary cards
//            - Monthly Vaccination Trend (line chart)
//            - Vaccinations by Health Post (bar chart)
//            - Vaccination Status: Completed/Pending/Overdue (donut chart)
//            - Vaccine-wise Administration (bar chart)
//            - Upcoming Due Vaccinations, next 30 days by week (bar chart)
//
// NOTE ON THE "WARD-WISE" CHART: the requested "Ward-wise Registered
// Children" chart needs a `ward` field on each child, which this app's
// data model doesn't currently collect (only free-text `address`). Adding
// fake/guessed ward numbers would mean showing made-up data on a real
// dashboard, which is worse than not showing it - so this chart is left
// out for now. If you want it for real, the fix is: add a `ward` dropdown
// (1-32, matching your municipality's ward count) to the Add Child form
// and staff walk-in registration form, save it on ChildModel, then this
// screen can group by it the same way the other bar charts work here.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/responsive_gap.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../../core/widgets/simple_bar_chart.dart';
import '../../../core/widgets/simple_donut_chart.dart';
import '../../../core/widgets/simple_line_chart.dart';
import '../../../core/services/analytics_service.dart';

class ReportsScreen extends StatefulWidget {
  final bool embedded;
  const ReportsScreen({super.key, this.embedded = false});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late Future<AnalyticsSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _future = AnalyticsSnapshot.compute();
  }

  Future<void> _refresh() async {
    setState(() => _future = AnalyticsSnapshot.compute());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<AnalyticsSnapshot>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) {
              return ListView(children: const [Padding(padding: EdgeInsets.symmetric(vertical: 100), child: Center(child: CircularProgressIndicator()))]);
            }
            final data = snap.data!;

            return ListView(
              padding: EdgeInsets.all(Responsive.w(20)),
              children: [
                ResponsiveContent(
                  maxWidth: 900,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('रिपोर्ट तथा तथ्याङ्क', style: AppTextStyles.h2),
                      VGap(4),
                      Text('वास्तविक डाटाबाट स्वचालित रूपमा गणना गरिएको', style: AppTextStyles.caption),
                      VGap(16),

                      // ---------------- KPI cards ----------------
                      GridView.count(
                        crossAxisCount: Responsive.screenWidth > 700 ? 3 : 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: Responsive.w(12),
                        crossAxisSpacing: Responsive.w(12),
                        childAspectRatio: 1.4,
                        children: [
                          _KpiCard(icon: Icons.child_care_rounded, label: 'कुल दर्ता बच्चाहरू', value: '${data.totalChildren}', color: AppColors.primaryBlue),
                          _KpiCard(icon: Icons.vaccines_rounded, label: 'कुल खोप लगाइयो', value: '${data.totalVaccinationsGiven}', color: AppColors.successGreen),
                          _KpiCard(icon: Icons.event_available_rounded, label: 'यो महिना ड्यू', value: '${data.dueThisMonth}', color: AppColors.warmYellow),
                          _KpiCard(icon: Icons.warning_amber_rounded, label: 'म्याद नाघेका बच्चाहरू', value: '${data.overdueChildrenCount}', color: AppColors.nepaliRed),
                          _KpiCard(icon: Icons.local_hospital_rounded, label: 'कुल स्वास्थ्य चौकी', value: '${data.totalHealthPosts}', color: AppColors.skyBlue),
                          _KpiCard(icon: Icons.pie_chart_rounded, label: 'खोप कभरेज', value: '${data.coveragePercent.toStringAsFixed(0)}%', color: AppColors.primaryBlue),
                        ],
                      ),
                      VGap(24),

                      SimpleLineChart(
                        title: 'मासिक खोप प्रवृत्ति (Monthly Trend)',
                        points: data.monthlyTrend,
                        lineColor: AppColors.primaryBlue,
                      ),
                      VGap(16),

                      SimpleBarChart(
                        title: 'केन्द्र अनुसार लगाइएको खोप (Vaccinations by Health Post)',
                        entries: data.vaccinationsByHealthPost,
                        barColor: AppColors.successGreen,
                      ),
                      VGap(16),

                      SimpleDonutChart(
                        title: 'खोप स्थिति (Completed / Pending / Overdue)',
                        slices: [
                          DonutSlice(label: 'पूरा भयो', value: data.statusCounts['completed'] ?? 0, color: AppColors.successGreen),
                          DonutSlice(label: 'बाँकी', value: data.statusCounts['pending'] ?? 0, color: AppColors.warmYellow),
                          DonutSlice(label: 'म्याद नाघेको', value: data.statusCounts['overdue'] ?? 0, color: AppColors.nepaliRed),
                        ],
                      ),
                      VGap(16),

                      SimpleBarChart(
                        title: 'खोप अनुसार प्रशासन (Vaccine-wise Administration)',
                        entries: data.vaccineWiseCounts,
                        barColor: AppColors.skyBlue,
                      ),
                      VGap(16),

                      SimpleBarChart(
                        title: 'आउँदो ३० दिनमा ड्यू खोपहरू (Upcoming, next 30 days)',
                        entries: data.upcomingByWeek,
                        barColor: AppColors.warmYellow,
                      ),
                      VGap(20),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    if (widget.embedded) return body;
    return Scaffold(backgroundColor: AppColors.offWhite, appBar: AppBar(title: const Text('रिपोर्ट')), body: body);
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _KpiCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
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
          Icon(icon, color: color, size: Responsive.w(22)),
          const Spacer(),
          Text(value, style: AppTextStyles.numberLarge.copyWith(color: color, fontSize: Responsive.sp(20))),
          Text(label, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
