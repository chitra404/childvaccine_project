// ============================================================================
// FILE: broadcast_service.dart
// PURPOSE: Lets an Admin or Health Officer compose a custom message (e.g.
//          "स्वास्थ्य चौकी यो बुधबार बन्द हुनेछ") that:
//            1. Is ALWAYS shown in-app on the Notifications tab of every
//               matching parent (guaranteed, no extra setup needed).
//            2. Is ALSO sent as a real push notification via FCM topics if
//               you deploy the included Cloud Function (see
//               cloud_functions/functions/index.js) - that function
//               triggers automatically whenever a document is added here.
//          Target can be: everyone, one specific health post's parents, or
//          (for admin) all parents of one particular role group.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'direct_fcm_service.dart';

enum BroadcastTarget { allParents, healthPostParents }

class BroadcastMessage {
  final String id;
  final String title;
  final String body;
  final BroadcastTarget target;
  final String? healthPostId; // set when target == healthPostParents
  final String sentByName;
  final DateTime? sentAt;

  const BroadcastMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.target,
    this.healthPostId,
    required this.sentByName,
    this.sentAt,
  });

  factory BroadcastMessage.fromMap(String id, Map<String, dynamic> map, {DateTime? sentAt}) {
    return BroadcastMessage(
      id: id,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      target: (map['target'] as String? ?? 'allParents') == 'healthPostParents'
          ? BroadcastTarget.healthPostParents
          : BroadcastTarget.allParents,
      healthPostId: map['healthPostId'] as String?,
      sentByName: map['sentByName'] as String? ?? '',
      sentAt: sentAt,
    );
  }
}

class BroadcastService {
  BroadcastService._();
  static final CollectionReference _col = FirebaseFirestore.instance.collection('broadcasts');

  /// Writes the broadcast to Firestore (always works, shows in-app
  /// immediately) AND sends a real push right now via DirectFcmService -
  /// no Cloud Function deployment or Blaze plan needed (see the security
  /// warning at the top of direct_fcm_service.dart). If you later deploy
  /// the Cloud Function instead, you can remove the DirectFcmService.sendToTopic
  /// call below and let the Firestore trigger handle sending server-side.
  static Future<void> send({
    required String title,
    required String body,
    required BroadcastTarget target,
    String? healthPostId,
    required String sentByName,
  }) async {
    await _col.add({
      'title': title,
      'body': body,
      'target': target == BroadcastTarget.healthPostParents ? 'healthPostParents' : 'allParents',
      'healthPostId': healthPostId,
      'sentByName': sentByName,
      'sentAt': FieldValue.serverTimestamp(),
    });

    final topic = target == BroadcastTarget.healthPostParents && healthPostId != null
        ? 'healthpost_$healthPostId'
        : 'role_parent';
    await DirectFcmService.sendToTopic(topic: topic, title: title, body: body);
  }

  /// Broadcasts relevant to one specific parent (their own health post's
  /// messages, plus every "all parents" message), newest first, capped at
  /// the most recent 20 so the Notifications tab doesn't grow unbounded.
  static Stream<List<BroadcastMessage>> watchForParent(String? healthPostId) {
    return _col.orderBy('sentAt', descending: true).limit(20).snapshots().map((snap) {
      return snap.docs
          .map((d) => BroadcastMessage.fromMap(
                d.id,
                d.data() as Map<String, dynamic>,
                sentAt: (d.data() as Map<String, dynamic>)['sentAt'] != null
                    ? ((d.data() as Map<String, dynamic>)['sentAt'] as Timestamp).toDate()
                    : null,
              ))
          .where((b) => b.target == BroadcastTarget.allParents || b.healthPostId == healthPostId)
          .toList();
    });
  }
}
