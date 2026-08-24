// ============================================================================
// FILE: direct_fcm_service.dart
// PURPOSE: DEMO-ONLY alternative to the Cloud Function in cloud_functions/.
//          Lets the app send a REAL push notification straight from Flutter
//          the instant Admin/Health Officer taps "Send broadcast" - with NO
//          Cloud Functions deployment and NO Firebase Blaze (paid) plan
//          needed.
//
// HOW: Firebase's FCM "send" API requires proof you're an admin of the
// project - normally that proof only exists safely on a server (that's
// what the Cloud Function version does). Here, that proof is a service
// account key file bundled INSIDE the app instead (assets/service_account.json).
// This file signs a short-lived Google OAuth token on-device, then calls
// FCM's HTTP v1 API directly.
//
// ⚠️ SECURITY WARNING - READ BEFORE USING IN ANYTHING REAL ⚠️
// Bundling a service account key inside an app means that key ships to
// every phone that installs the app. Anyone technical enough to unpack the
// APK/IPA can extract it and use it to send push notifications - or worse,
// depending on what permissions that service account has - AS your app,
// forever, until you revoke the key in Firebase Console. This is a well
// known, deliberate trade-off some student/demo projects accept to avoid
// needing a paid plan or a real backend server. It is NOT recommended for
// any app with real users. The proper fix later is deleting this file's
// usage and switching back to the Cloud Function in cloud_functions/,
// which keeps the key server-side where it can't be extracted.
// ============================================================================

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class DirectFcmService {
  DirectFcmService._();

  static const _scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
  static AutoRefreshingAuthClient? _client;
  static String? _projectId;

  /// Loads assets/service_account.json and prepares an authenticated
  /// client. Safe to call repeatedly - reuses the same client once ready.
  static Future<AutoRefreshingAuthClient> _getClient() async {
    if (_client != null) return _client!;

    final jsonStr = await rootBundle.loadString('assets/service_account.json');
    final Map<String, dynamic> jsonMap = jsonDecode(jsonStr);

    if (jsonMap.containsKey('_INSTRUCTIONS')) {
      throw Exception(
        'assets/service_account.json is still the placeholder file - '
        'follow the steps written inside it before broadcasts can push. '
        '(This does not affect the in-app notification list, which always '
        'works regardless.)',
      );
    }

    _projectId = jsonMap['project_id'] as String;
    final credentials = ServiceAccountCredentials.fromJson(jsonMap);
    _client = await clientViaServiceAccount(credentials, _scopes);
    return _client!;
  }

  /// Sends a push notification to every device subscribed to [topic]
  /// (e.g. "role_parent", "healthpost_<id>", "all_users" - same topic
  /// names already used by push_notification_service.dart).
  static Future<void> sendToTopic({
    required String topic,
    required String title,
    required String body,
  }) async {
    try {
      final client = await _getClient();
      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send',
      );

      final response = await client.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': {
            'topic': topic,
            'notification': {'title': title, 'body': body},
          },
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('FCM send failed (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      // Deliberately does NOT rethrow into the caller's UI flow - a failed
      // push send should never block the broadcast from being saved and
      // shown in-app (that part always works independently). Whoever
      // called this should still show their own success message for the
      // in-app save; this is best-effort on top of that.
      // ignore: avoid_print
      print('DirectFcmService: push send failed - $e');
    }
  }

  /// Sends a push notification to ONE specific device via its FCM
  /// registration token (saved on users/{uid}.fcmToken by
  /// push_notification_service.dart at login). Used for the "remind
  /// today's due parents" feature, which needs to reach only the
  /// specific parents who actually have a dose due today - a topic
  /// broadcast can't target that precisely.
  static Future<bool> sendToToken({
    required String token,
    required String title,
    required String body,
  }) async {
    try {
      final client = await _getClient();
      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send',
      );

      final response = await client.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': {
            'token': token,
            'notification': {'title': title, 'body': body},
          },
        }),
      );

      if (response.statusCode != 200) {
        // ignore: avoid_print
        print('DirectFcmService.sendToToken failed (${response.statusCode}): ${response.body}');
        return false;
      }
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('DirectFcmService.sendToToken failed - $e');
      return false;
    }
  }
}
