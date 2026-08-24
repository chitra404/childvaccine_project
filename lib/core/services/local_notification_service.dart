// ============================================================================
// FILE: local_notification_service.dart
// PURPOSE: Android does NOT automatically show a system notification popup
//          for FCM messages while the app is open (foreground) - it only
//          does that automatically when the app is backgrounded/closed.
//          This service manually draws a real system-tray notification
//          (same category as a music player's notification, WhatsApp
//          message popup, etc.) the instant a foreground push arrives, so
//          the experience is consistent whether the app is open or not.
// ============================================================================

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const _channel = AndroidNotificationChannel(
    'push_foreground_channel',
    'सूचनाहरू',
    description: 'App notifications (broadcasts, vaccine reminders)',
    importance: Importance.max, // required for a heads-up popup banner, not just a silent tray icon
  );

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  static Future<void> show({required String? title, required String? body}) async {
    if (title == null && body == null) return;

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // unique-ish id so multiple notifications stack instead of replacing each other
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }
}
