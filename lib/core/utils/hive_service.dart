// ============================================================================
// FILE: hive_service.dart
// PURPOSE: Wraps Hive (local NoSQL database) to cache children and vaccine
//          records locally. When the parent's device has no internet, the app
//          still works — reads from Hive. When internet comes back, we sync
//          any pending writes (new children added, doses marked taken) up to
//          Firestore. This is "offline-first" architecture.
//
//          HOW IT WORKS:
//          1. Parent opens app → check if Firestore is reachable (quick timeout)
//          2. If YES: load from Firestore, write to Hive as cache
//          3. If NO: load from Hive, show "OFFLINE MODE" banner
//          4. Any edits in offline mode go to Hive first, flagged "pending_sync"
//          5. When internet returns, retry Firestore writes and clear the flag
// ============================================================================

import 'package:hive_flutter/hive_flutter.dart';
import '../../models/child_model.dart';
import '../../models/vaccine_record_model.dart';

class HiveService {
  static const String childrenBoxName = 'children_box';
  static const String schedulesBoxName = 'schedules_box';
  static const String syncPendingBoxName = 'sync_pending_box';
  static const String settingsBoxName = 'settings_box';

  // Initialize Hive — call this ONCE in main.dart before Firebase.initializeApp()
  static Future<void> init() async {
    await Hive.initFlutter();
    // Register adapters so Hive knows how to serialize our custom objects
    // (In real Hive, you'd generate these with @HiveType/@HiveField, but for
    // simplicity we're storing as Maps and reconstructing via fromMap())
    await Hive.openBox(childrenBoxName);
    await Hive.openBox(schedulesBoxName);
    await Hive.openBox(syncPendingBoxName);
    await Hive.openBox(settingsBoxName);
  }

  // Save a child to local Hive cache
  static Future<void> saveChildLocal(ChildModel child) async {
    final box = Hive.box(childrenBoxName);
    await box.put(child.id, child.toMap());
  }

  // Load all children from local Hive cache
  static Future<List<ChildModel>> loadChildrenLocal() async {
    final box = Hive.box(childrenBoxName);
    return box.values
        .map((data) => ChildModel.fromMap(Map<String, dynamic>.from(data)))
        .toList();
  }

  // Remove one child (and their cached schedule) - used when a parent
  // deletes a child from the "My Children" screen.
  static Future<void> deleteChildLocal(String childId) async {
    await Hive.box(childrenBoxName).delete(childId);
    await Hive.box(schedulesBoxName).delete(childId);
  }

  // Simple key-value settings (language display preference, etc.)
  static Future<void> saveLanguagePreference(bool preferEnglish) async {
    await Hive.box(settingsBoxName).put('preferEnglishDisplay', preferEnglish);
  }

  static Future<bool> loadLanguagePreference() async {
    final box = Hive.box(settingsBoxName);
    return box.get('preferEnglishDisplay', defaultValue: false) as bool;
  }

  // Tracks whether the first-launch permission onboarding (location +
  // notifications) has already been shown, so it only appears once ever,
  // not on every app open.
  static Future<bool> hasSeenPermissionOnboarding() async {
    final box = Hive.box(settingsBoxName);
    return box.get('hasSeenPermissionOnboarding', defaultValue: false) as bool;
  }

  static Future<void> markPermissionOnboardingSeen() async {
    await Hive.box(settingsBoxName).put('hasSeenPermissionOnboarding', true);
  }

  // Save a child's full vaccine schedule to local cache
  static Future<void> saveScheduleLocal(String childId, List<VaccineRecordModel> schedule) async {
    final box = Hive.box(schedulesBoxName);
    final scheduleList = schedule.map((r) => r.toMap()).toList();
    await box.put(childId, scheduleList);
  }

  // Load a child's vaccine schedule from local cache
  static Future<List<VaccineRecordModel>> loadScheduleLocal(String childId) async {
    final box = Hive.box(schedulesBoxName);
    final data = box.get(childId);
    if (data == null) return [];
    return (data as List)
        .map((item) => VaccineRecordModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  // Mark a dose as "pending sync" — used when we mark a dose taken while offline
  // so we know to retry the Firestore write once internet returns
  static Future<void> markPendingSync(String childId, int doseIndex) async {
    final box = Hive.box(syncPendingBoxName);
    final key = '${childId}_dose_$doseIndex';
    await box.put(key, {'childId': childId, 'doseIndex': doseIndex, 'timestamp': DateTime.now().toString()});
  }

  // Get all pending syncs (used by AppState to retry Firestore writes)
  static Future<List<Map<String, dynamic>>> getPendingSyncs() async {
    final box = Hive.box(syncPendingBoxName);
    return box.values.map((v) => Map<String, dynamic>.from(v)).toList();
  }

  // Clear a pending sync after it succeeds on Firestore
  static Future<void> clearPendingSync(String childId, int doseIndex) async {
    final box = Hive.box(syncPendingBoxName);
    final key = '${childId}_dose_$doseIndex';
    await box.delete(key);
  }

  // Clear all local data (used for logout)
  static Future<void> clearAll() async {
    await Hive.box(childrenBoxName).clear();
    await Hive.box(schedulesBoxName).clear();
    await Hive.box(syncPendingBoxName).clear();
  }
}
