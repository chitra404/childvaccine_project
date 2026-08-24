// ============================================================================
// FILE: push_notification_service.dart
// PURPOSE: Real push notifications (Firebase Cloud Messaging) - this is
//          what lets a notification arrive even when the app is closed,
//          for demonstrating in your defense. Handles:
//            1. Requesting notification permission
//            2. Getting the device's FCM token and saving it on the
//               user's Firestore profile (so a Cloud Function could target
//               a specific person later, if you deploy one - see
//               cloud_functions/ in this project)
//            3. Subscribing to TOPICS based on role, so the Admin/Health
//               Officer broadcast feature (and Firebase Console's manual
//               "Send test message" campaign) can target a whole group
//               instantly with ZERO backend code:
//                 - "role_parent" / "role_healthOfficer" / "role_admin"
//                 - "all_users"
//                 - "healthpost_<id>" (parents/officers of one specific post)
//            4. Foreground message handling (broadcasts to a stream so any
//               screen can show an in-app banner, since Android does NOT
//               auto-show a system notification while the app is open in
//               the foreground)
//            5. Background/terminated messages are shown AUTOMATICALLY by
//               the OS + FCM plugin as long as the message includes a
//               "notification" payload (not just silent "data") - this
//               needs NO extra code here, it's built into FCM.
//
// FOR YOUR DEFENSE DEMO: the simplest way to prove push notifications
// genuinely work, with ZERO Cloud Function deployment needed, is:
//   Firebase Console -> Engage -> Messaging -> "New campaign" -> Notifications
//   -> write a title/body -> under "Target" choose "Topic" -> type e.g.
//   "role_parent" -> Send. Every parent's phone with the app installed
//   (even closed) will receive it within seconds. This is genuine, real
//   FCM delivery - nothing fake about it.
// ============================================================================

import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/user_model.dart';

/// Must be a TOP-LEVEL (or static) function - FCM requires this exact
/// signature to handle messages that arrive while the app is fully
/// terminated (not just backgrounded). Registered in main.dart.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Intentionally minimal: the OS + FCM plugin already display the system
  // notification automatically for "notification" payloads. This handler
  // exists so a background "data-only" message could also be processed
  // later (e.g. silently updating local cache) if ever needed.
}

class PushNotificationService {
  PushNotificationService._();

  static bool _initialized = false;

  // Simple broadcast stream so any currently-visible screen (e.g. a
  // top-level banner host in main.dart) can react to a foreground push
  // without needing a full state-management wire-up.
  static final _foregroundMessageController = StreamController<RemoteMessage>.broadcast();
  static Stream<RemoteMessage> get onForegroundMessage => _foregroundMessageController.stream;

  static Future<void> initialize(UserModel user) async {
    if (_initialized) return; // avoid double-subscribing on hot restarts within the same session
    _initialized = true;

    final messaging = FirebaseMessaging.instance;

    try {
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {
      // Permission dialog may have already been answered during the
      // first-launch onboarding screen - safe to continue either way.
    }

    // ---- Save this device's token so a future Cloud Function could target this exact person ----
    try {
      final token = await messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({'fcmToken': token});
      }
      // Keep the saved token fresh if it ever rotates.
      messaging.onTokenRefresh.listen((newToken) {
        FirebaseFirestore.instance.collection('users').doc(user.uid).update({'fcmToken': newToken});
      });
    } catch (e) {
      debugPrint('PushNotificationService: could not save FCM token ($e)');
    }

    // ---- Subscribe to role + "everyone" topics for group broadcasts ----
    try {
      await messaging.subscribeToTopic('all_users');
      await messaging.subscribeToTopic('role_${userRoleToString(user.role)}');
      if (user.healthPostId != null) {
        await messaging.subscribeToTopic('healthpost_${user.healthPostId}');
      }
    } catch (e) {
      debugPrint('PushNotificationService: topic subscription failed ($e)');
    }

    // ---- Foreground handling: forward to the stream so a UI banner can show it ----
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _foregroundMessageController.add(message);
    });
  }

  static Future<void> unsubscribeFromHealthPost(String healthPostId) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic('healthpost_$healthPostId');
    } catch (_) {}
  }
}
