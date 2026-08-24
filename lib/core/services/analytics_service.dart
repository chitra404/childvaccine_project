// ============================================================================
// FILE: analytics_service.dart
// PURPOSE: Computes every number the Admin Reports dashboard needs, straight
//          from real Firestore data (children + their doses subcollections +
//          health posts) - no fake/sample data. Firestore doesn't support
//          server-side GROUP BY/aggregation across subcollections, so this
//          fetches everything once (children, then each child's doses in
//          parallel) and computes all aggregates client-side in one pass.
//          For a college-project-scale dataset (dozens to low hundreds of
//          children) this is fast and simple; if the dataset ever grows to
//          thousands of children, this would need to move to scheduled
//          Cloud Functions writing pre-aggregated summary documents instead.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/vaccine_record_model.dart';
import '../../models/health_post_model.dart';
import 'health_post_service.dart';

class AnalyticsSnapshot {
  final int totalChildren;
  final int totalHealthPosts;
  final int totalVaccinationsGiven;
  final int dueThisMonth;
  final int overdueChildrenCount;
  final double coveragePercent; // fully-completed children / total children * 100

  final List<MapEntry<String, int>> monthlyTrend; // "२०८२ साउन" -> count, last 6 months, oldest first
  final List<MapEntry<String, int>> vaccinationsByHealthPost; // post name -> taken count
  final Map<String, int> statusCounts; // completed / pending / overdue
  final List<MapEntry<String, int>> vaccineWiseCounts; // vaccine/dose name -> taken count
  final List<MapEntry<String, int>> upcomingByWeek; // "यो हप्ता" etc -> count (next 30 days)

  const AnalyticsSnapshot({
    required this.totalChildren,
    required this.totalHealthPosts,
    required this.totalVaccinationsGiven,
    required this.dueThisMonth,
    required this.overdueChildrenCount,
    required this.coveragePercent,
    required this.monthlyTrend,
    required this.vaccinationsByHealthPost,
    required this.statusCounts,
    required this.vaccineWiseCounts,
    required this.upcomingByWeek,
  });

  static const _nepaliMonths = [
    'जनवरी', 'फेब्रुअरी', 'मार्च', 'अप्रिल', 'मे', 'जुन',
    'जुलाई', 'अगस्ट', 'सेप्टेम्बर', 'अक्टोबर', 'नोभेम्बर', 'डिसेम्बर',
  ];

  static Future<AnalyticsSnapshot> compute() async {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();

    final healthPosts = await HealthPostService.watchAllHealthPosts().first;
    final postNameById = {for (final p in healthPosts) p.id: p.name};

    final childrenSnapshot = await firestore.collection('children').get();
    final totalChildren = childrenSnapshot.docs.length;

    // Fetch every child's doses subcollection IN PARALLEL.
    final allDosesPerChild = await Future.wait(childrenSnapshot.docs.map((doc) async {
      final dosesSnap = await doc.reference.collection('doses').get();
      final healthPostId = (doc.data())['healthPostId'] as String?;
      return _ChildDoses(
        homeHealthPostId: healthPostId,
        records: dosesSnap.docs.map((d) => VaccineRecordModel.fromMap(d.data())).toList(),
      );
    }));

    int totalVaccinationsGiven = 0;
    int dueThisMonth = 0;
    int fullyCompletedChildren = 0;
    final Set<String> overdueChildIds = {};
    final Map<String, int> monthlyTrendMap = {}; // "yyyy-MM" -> count
    final Map<String, int> byPostCount = {};
    final Map<String, int> statusCounts = {'completed': 0, 'pending': 0, 'overdue': 0};
    final Map<String, int> vaccineWiseMap = {};
    final Map<String, int> upcomingWeekMap = {'यो हप्ता': 0, 'अर्को हप्ता': 0, 'हप्ता ३': 0, 'हप्ता ४': 0};

    for (int i = 0; i < childrenSnapshot.docs.length; i++) {
      final childId = childrenSnapshot.docs[i].id;
      final childDoses = allDosesPerChild[i];
      bool allTakenForThisChild = childDoses.records.isNotEmpty;
      bool hasOverdue = false;

      for (final record in childDoses.records) {
        // ---- vaccinations given + monthly trend + by-post + vaccine-wise ----
        if (record.takenDate != null) {
          totalVaccinationsGiven++;
          final takenMonthKey = '${record.takenDate!.year}-${record.takenDate!.month.toString().padLeft(2, '0')}';
          monthlyTrendMap[takenMonthKey] = (monthlyTrendMap[takenMonthKey] ?? 0) + 1;

          final postId = record.healthPostId ?? childDoses.homeHealthPostId;
          final postName = postNameById[postId] ?? 'अज्ञात केन्द्र';
          byPostCount[postName] = (byPostCount[postName] ?? 0) + 1;

          vaccineWiseMap[record.doseInfo.vaccineName] = (vaccineWiseMap[record.doseInfo.vaccineName] ?? 0) + 1;
        } else {
          allTakenForThisChild = false;
        }

        // ---- status buckets ----
        switch (record.status) {
          case VaccineStatus.completed:
            statusCounts['completed'] = statusCounts['completed']! + 1;
            break;
          case VaccineStatus.overdue:
            statusCounts['overdue'] = statusCounts['overdue']! + 1;
            hasOverdue = true;
            break;
          default:
            statusCounts['pending'] = statusCounts['pending']! + 1;
        }

        // ---- due this month (not yet taken, scheduled within current AD month) ----
        if (record.takenDate == null && record.scheduledDate.year == now.year && record.scheduledDate.month == now.month) {
          dueThisMonth++;
        }

        // ---- upcoming in next 30 days, bucketed by week ----
        if (record.takenDate == null) {
          final daysUntil = record.scheduledDate.difference(DateTime(now.year, now.month, now.day)).inDays;
          if (daysUntil >= 0 && daysUntil <= 30) {
            if (daysUntil <= 6) {
              upcomingWeekMap['यो हप्ता'] = upcomingWeekMap['यो हप्ता']! + 1;
            } else if (daysUntil <= 13) {
              upcomingWeekMap['अर्को हप्ता'] = upcomingWeekMap['अर्को हप्ता']! + 1;
            } else if (daysUntil <= 20) {
              upcomingWeekMap['हप्ता ३'] = upcomingWeekMap['हप्ता ३']! + 1;
            } else {
              upcomingWeekMap['हप्ता ४'] = upcomingWeekMap['हप्ता ४']! + 1;
            }
          }
        }
      }

      if (hasOverdue) overdueChildIds.add(childId);
      if (allTakenForThisChild) fullyCompletedChildren++;
    }

    // Build last-6-month trend labels (oldest -> newest), filling in 0 for
    // months with no vaccinations so the line chart doesn't skip gaps.
    final trend = <MapEntry<String, int>>[];
    for (int i = 5; i >= 0; i--) {
      final monthDate = DateTime(now.year, now.month - i, 1);
      final key = '${monthDate.year}-${monthDate.month.toString().padLeft(2, '0')}';
      final label = _nepaliMonths[monthDate.month - 1];
      trend.add(MapEntry(label, monthlyTrendMap[key] ?? 0));
    }

    final byPostEntries = byPostCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final vaccineWiseEntries = vaccineWiseMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return AnalyticsSnapshot(
      totalChildren: totalChildren,
      totalHealthPosts: healthPosts.length,
      totalVaccinationsGiven: totalVaccinationsGiven,
      dueThisMonth: dueThisMonth,
      overdueChildrenCount: overdueChildIds.length,
      coveragePercent: totalChildren == 0 ? 0 : (fullyCompletedChildren / totalChildren * 100),
      monthlyTrend: trend,
      vaccinationsByHealthPost: byPostEntries.take(6).toList(),
      statusCounts: statusCounts,
      vaccineWiseCounts: vaccineWiseEntries.take(8).toList(),
      upcomingByWeek: upcomingWeekMap.entries.toList(),
    );
  }
}

class _ChildDoses {
  final String? homeHealthPostId;
  final List<VaccineRecordModel> records;
  _ChildDoses({required this.homeHealthPostId, required this.records});
}
