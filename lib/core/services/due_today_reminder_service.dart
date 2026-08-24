// ============================================================================
// FILE: due_today_reminder_service.dart
// PURPOSE: Backs the "आज ड्यु भएका अभिभावकलाई सूचना पठाउनुहोस्" (notify
//          today's due parents) button on the Officer and Admin dashboards.
//          For every child with at least one dose due TODAY (Nepal time,
//          via NepalTime) and not yet taken/skipped, looks up that child's
//          parent account and sends a REAL system-tray push notification
//          straight to that parent's phone using DirectFcmService
//          (FCM HTTP v1 API, free tier - no Cloud Functions, no card).
//
//          This is deliberately per-parent (not a topic broadcast) so only
//          the parents who actually have something due today get pinged,
//          not every parent at the health post.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/child_model.dart';
import '../../models/vaccine_record_model.dart';
import 'direct_fcm_service.dart';
import '../utils/nepal_time.dart';

class DueTodayReminderResult {
  final int childrenDueToday;
  final int parentsNotified;
  final int parentsMissingToken; // has account, but no fcmToken saved (never opened app / denied permission)
  final int parentsMissingAccount; // child has no linked parentId at all
  const DueTodayReminderResult({
    required this.childrenDueToday,
    required this.parentsNotified,
    required this.parentsMissingToken,
    required this.parentsMissingAccount,
  });
}

class DueTodayReminderService {
  DueTodayReminderService._();

  static final _usersCol = FirebaseFirestore.instance.collection('users');

  /// [childrenWithSchedules] should already be scoped to whoever is
  /// pressing the button (Officer -> their own health post's children,
  /// Admin -> everyone) - reuses AppState's already-loaded data instead of
  /// re-querying Firestore from scratch.
  static Future<DueTodayReminderResult> remindDueToday(
    Map<ChildModel, List<VaccineRecordModel>> childrenWithSchedules,
  ) async {
    // One push per PARENT, not per child/dose - a parent with two kids
    // both due today should get one notification, not two.
    final Map<String, List<String>> childNamesByParentId = {};
    int missingAccount = 0;

    for (final entry in childrenWithSchedules.entries) {
      final child = entry.key;
      final hasDueToday = entry.value.any((r) =>
          r.takenDate == null && r.skipReason == null && NepalTime.isToday(r.scheduledDate));
      if (!hasDueToday) continue;

      if (child.parentId.isEmpty) {
        missingAccount++;
        continue;
      }
      childNamesByParentId.putIfAbsent(child.parentId, () => []).add(child.name);
    }

    int notified = 0;
    int missingToken = 0;

    for (final parentEntry in childNamesByParentId.entries) {
      final parentId = parentEntry.key;
      final childNames = parentEntry.value;

      final userDoc = await _usersCol.doc(parentId).get();
      final token = (userDoc.data() as Map<String, dynamic>?)?['fcmToken'] as String?;
      if (token == null || token.isEmpty) {
        missingToken++;
        continue;
      }

      final title = 'आज खोप लगाउने दिन हो';
      final body = childNames.length == 1
          ? '${childNames.first} को आज खोप तोकिएको छ। नजिकको खोप केन्द्रमा जानुहोस्।'
          : '${childNames.join(", ")} को आज खोप तोकिएको छ। नजिकको खोप केन्द्रमा जानुहोस्।';

      final sent = await DirectFcmService.sendToToken(token: token, title: title, body: body);
      if (sent) notified++;
    }

    return DueTodayReminderResult(
      childrenDueToday: childNamesByParentId.values.fold(0, (sum, names) => sum + names.length),
      parentsNotified: notified,
      parentsMissingToken: missingToken,
      parentsMissingAccount: missingAccount,
    );
  }
}
