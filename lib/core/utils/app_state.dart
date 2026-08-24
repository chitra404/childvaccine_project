// ============================================================================
// FILE: app_state.dart
// KAAM: Yo app ko "brain" ho - login, children list, ra vaccine schedule
//       sabai yehi file le manage garcha. Provider package use garera yo
//       state lai jaha pani access garna milcha (context.watch<AppState>()).
//
//       ROLE-AWARE:
//       - Parent: `children` holds only their own kids (query by parentId).
//       - Health Officer: `children` holds every child assigned to their
//         own healthPostId (query by healthPostId) so they can update
//         vaccination status for their center's patients.
//       - Admin: does not use `children` directly - admin screens query
//         health posts / user accounts through their own services.
//
//       OFFLINE-FIRST DESIGN (parent side only):
//       - Jaba internet cha: Firestore ma save huncha, ani Hive ma backup
//         copy pani rakhincha.
//       - Jaba internet chaina: Hive ma matra save huncha, "pending sync"
//         flag lagaeko huncha. Internet aayepachi automatically sync huncha.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/child_model.dart';
import '../../models/vaccine_record_model.dart';
import '../../models/user_model.dart';
import 'schedule_calculator.dart';
import 'hive_service.dart';
import '../services/auth_service.dart';

class AppState extends ChangeNotifier {
  // -------------------- AUTH STATE --------------------
  UserModel? currentUser;
  bool get isLoggedIn => currentUser != null;
  String get userName => currentUser?.name ?? '';
  UserRole get userRole => currentUser?.role ?? UserRole.parent;
  String? get userId => currentUser?.uid;

  // Internet connection cha ki chaina bhanne flag - UI ma "offline mode"
  // banner dekhauna use garincha.
  bool isOffline = false;

  /// Called right after Firebase Auth + Firestore profile fetch succeeds
  /// (login, register, or splash-screen auto-login). Loads the right data
  /// set depending on the account's role.
  void setCurrentUser(UserModel user) {
    currentUser = user;
    justLoggedIn = true; // powers the "welcome" notification shown once right after sign-in - see notifications_screen.dart
    notifyListeners();

    if (user.role == UserRole.parent) {
      _loadChildrenByParent(user.uid);
    } else if (user.role == UserRole.healthOfficer && user.healthPostId != null) {
      loadChildrenForHealthPost(user.healthPostId!);
    }
  }

  // Set true for one moment right after login/register/auto-login, so the
  // Notifications screen can show a "आफ्नो खातामा लगइन हुनुभयो" welcome
  // card - a simple, guaranteed-to-fire demonstration that notifications
  // are wired up correctly, useful to show during your defense.
  bool justLoggedIn = false;
  void clearJustLoggedInFlag() {
    justLoggedIn = false;
    notifyListeners();
  }

  Future<void> logout() async {
    currentUser = null;
    children.clear();
    _schedules.clear();
    notifyListeners();
    await AuthService.logout();
  }

  // Simple display preference (fixes the dead "भाषा (Language)" profile
  // option, which previously did nothing when tapped). true = show the
  // English name first on cards where both are available; false = Nepali
  // first (default). Persisted locally so it survives app restarts.
  bool preferEnglishDisplay = false;

  Future<void> setPreferEnglishDisplay(bool value) async {
    preferEnglishDisplay = value;
    await HiveService.saveLanguagePreference(value);
    notifyListeners();
  }

  Future<void> loadLanguagePreference() async {
    preferEnglishDisplay = await HiveService.loadLanguagePreference();
    notifyListeners();
  }

  /// Fixes the dead "प्रोफाइल सम्पादन (Edit Profile)" option - actually
  /// updates the users/{uid} Firestore document and the in-memory
  /// currentUser so the change reflects immediately across the app.
  Future<void> updateProfile({required String name, required String nameEn, required String phone}) async {
    final user = currentUser;
    if (user == null) return;
    final updated = UserModel(
      uid: user.uid,
      name: name,
      nameEn: nameEn,
      email: user.email,
      phone: phone,
      role: user.role,
      healthPostId: user.healthPostId,
      isActive: user.isActive,
      createdBy: user.createdBy,
    );
    currentUser = updated;
    notifyListeners();
    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'name': name,
      'nameEn': nameEn,
      'phone': phone,
    });
  }

  /// Fixes the dead "मेरा बच्चाहरू (My Children)" option - lets a parent
  /// remove a child they added by mistake. Deletes the child document AND
  /// its doses subcollection, plus the local cache/Hive copy.
  Future<void> deleteChild(String childId) async {
    children.removeWhere((c) => c.id == childId);
    _schedules.remove(childId);
    notifyListeners();

    await HiveService.deleteChildLocal(childId);

    final dosesSnapshot = await _childrenCollection.doc(childId).collection('doses').get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in dosesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_childrenCollection.doc(childId));
    await batch.commit();
  }

  // -------------------- FIRESTORE REFERENCE --------------------
  final CollectionReference _childrenCollection = FirebaseFirestore.instance.collection('children');

  // -------------------- CHILDREN + SCHEDULES (in-memory cache) --------------------
  final Map<String, List<VaccineRecordModel>> _schedules = {};
  final List<ChildModel> children = [];

  /// Naya child add garne function (parent side, and also used by
  /// Admin/Health Officer "स्टाफले थप्ने" flow). Pahile local list ra
  /// Hive ma save garcha (instant UI update + offline backup), ani
  /// Firestore ma try garcha.
  ///
  /// [alreadyTakenDoseIndexes] - used when an Admin/Officer is registering
  /// a child who has ALREADY received some doses elsewhere (e.g. transferring
  /// paper records into the system). Those dose indexes are immediately
  /// marked taken+verified instead of appearing as pending.
  // `alreadyTakenDoseDates` maps schedule index -> the ACTUAL date that
  // dose was given (e.g. entered from a paper card during walk-in
  // registration). Previously this always stamped DateTime.now(), which
  // was wrong for any dose given in the past. Falls back to today only if
  // a ticked index has no date supplied (shouldn't normally happen since
  // the UI now always asks for a date).
  Future<void> addChild(
    ChildModel child, {
    List<int>? alreadyTakenDoseIndexes,
    Map<int, DateTime>? alreadyTakenDoseDates,
  }) async {
    children.add(child);
    final schedule = ScheduleCalculator.generateScheduleFromDOB(child.dateOfBirth, gender: child.gender);

    if (alreadyTakenDoseIndexes != null) {
      for (final idx in alreadyTakenDoseIndexes) {
        if (idx >= 0 && idx < schedule.length) {
          schedule[idx].takenDate = alreadyTakenDoseDates?[idx] ?? DateTime.now();
          schedule[idx].verifiedByOfficer = true;
          schedule[idx].healthPostId = child.healthPostId;
        }
      }
    }

    _schedules[child.id] = schedule;
    notifyListeners();

    await HiveService.saveChildLocal(child);
    await HiveService.saveScheduleLocal(child.id, schedule);

    await _childrenCollection.doc(child.id).set({
      ...child.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    final batch = FirebaseFirestore.instance.batch();
    final dosesRef = _childrenCollection.doc(child.id).collection('doses');
    for (final record in schedule) {
      batch.set(dosesRef.doc('dose_${record.doseInfo.doseNumber}'), record.toMap());
    }
    await batch.commit();

    isOffline = false;
    notifyListeners();
  }

  List<VaccineRecordModel> scheduleFor(String childId) {
    return _schedules[childId] ?? [];
  }

  /// Parent le "Yes, vaccine taken" tick garda yo function call huncha.
  /// NOTE: This only records WHEN the dose was actually taken - it does
  /// NOT move any other dose's due date. Every dose stays anchored to the
  /// child's date of birth (see schedule_calculator.dart).
  Future<void> markDoseTaken(String childId, int doseIndex, {String? sideEffectNote, DateTime? takenDate}) async {
    final schedule = _schedules[childId];
    if (schedule == null) return;

    // Bug fix: this used to always stamp DateTime.now() with no way for
    // the parent to say "it was actually given on this earlier date" -
    // now takes the same optional real-date override the officer's
    // markDoseTakenByOfficer already had.
    schedule[doseIndex].takenDate = takenDate ?? DateTime.now();
    schedule[doseIndex].sideEffectNote = sideEffectNote;

    notifyListeners();
    await HiveService.saveScheduleLocal(childId, schedule);
    await _persistScheduleFrom(childId, schedule, doseIndex);
  }

  /// Health Officer confirms a dose was administered at their post - marks
  /// it verified (distinct from a parent's own unverified self-report).
  /// Same as above: only records the actual taken date, does not shift
  /// any other dose's due date.
  Future<void> markDoseTakenByOfficer(
    String childId,
    int doseIndex, {
    required String healthPostId,
    String? note,
    DateTime? takenDate,
  }) async {
    final schedule = _schedules[childId];
    if (schedule == null) return;

    schedule[doseIndex].takenDate = takenDate ?? DateTime.now();
    schedule[doseIndex].sideEffectNote = note;
    schedule[doseIndex].healthPostId = healthPostId;
    schedule[doseIndex].verifiedByOfficer = true;

    notifyListeners();
    await _persistScheduleFrom(childId, schedule, doseIndex);
  }

  /// Health Officer marks a dose as skipped (child couldn't be vaccinated
  /// this visit) with a reason. The dose is automatically rescheduled to a
  /// suitable future date instead of just staying overdue forever.
  Future<void> markDoseSkipped(
    String childId,
    int doseIndex,
    SkipReason reason, {
    String? note,
    required String healthPostId,
  }) async {
    final schedule = _schedules[childId];
    if (schedule == null) return;

    final record = schedule[doseIndex];
    final newDate = record.applySkip(reason, note: note, byHealthPostId: healthPostId);

    // Replace with a fresh record at the rescheduled date, but clear the
    // skip fields on the NEW future entry so it displays as "upcoming"
    // again once its window approaches, while keeping history of why it
    // moved via skipNote/skipReason on this same record for the report.
    schedule[doseIndex] = VaccineRecordModel(
      doseInfo: record.doseInfo,
      scheduledDate: newDate,
      skipReason: reason,
      skipNote: note,
      healthPostId: healthPostId,
    );

    notifyListeners();
    await _persistScheduleFrom(childId, schedule, doseIndex);
  }

  Future<void> _persistScheduleFrom(String childId, List<VaccineRecordModel> schedule, int fromIndex) async {
    try {
      final batch = FirebaseFirestore.instance.batch();
      final dosesRef = _childrenCollection.doc(childId).collection('doses');
      for (int i = fromIndex; i < schedule.length; i++) {
        final record = schedule[i];
        batch.set(dosesRef.doc('dose_${record.doseInfo.doseNumber}'), record.toMap());
      }
      await batch.commit();
      isOffline = false;
    } catch (e) {
      await HiveService.markPendingSync(childId, fromIndex);
      isOffline = true;
    }
    notifyListeners();
  }

  /// Parent ko children Firestore bata load garne function.
  Future<void> _loadChildrenByParent(String parentId) async {
    await _loadChildrenByQuery(_childrenCollection.where('parentId', isEqualTo: parentId));
  }

  /// Health Officer ko assigned post ka sabai children load garne.
  Future<void> loadChildrenForHealthPost(String healthPostId) async {
    await _loadChildrenByQuery(_childrenCollection.where('healthPostId', isEqualTo: healthPostId));
  }

  /// Bug fix: Admin accounts never had ANY children loaded into AppState
  /// (setCurrentUser only loads for parent/officer roles) - so there was
  /// no way for an admin-side feature (like "remind today's due parents")
  /// to see every child nationwide. Called on-demand right before that
  /// action runs, rather than on every admin login, since loading every
  /// child + their full dose history isn't needed for the rest of the
  /// admin dashboard (which uses lightweight Firestore count streams
  /// instead - see admin_dashboard_tab.dart).
  Future<void> loadAllChildrenForAdmin() async {
    await _loadChildrenByQuery(_childrenCollection);
  }

  Future<void> _loadChildrenByQuery(Query query) async {
    try {
      final snapshot = await query.get();

      children.clear();
      _schedules.clear();

      // Fetch every child's doses subcollection IN PARALLEL instead of one
      // at a time - noticeably faster once a parent/officer has several
      // children (N sequential round-trips -> 1 round-trip's worth of wait).
      final results = await Future.wait(snapshot.docs.map((doc) async {
        final child = ChildModel.fromMap(doc.data() as Map<String, dynamic>);
        final dosesSnapshot = await doc.reference.collection('doses').get();
        final schedule = dosesSnapshot.docs
            .map((d) => VaccineRecordModel.fromMap(d.data()))
            .toList()
          ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
        return MapEntry(child, schedule);
      }));

      for (final entry in results) {
        children.add(entry.key);
        _schedules[entry.key.id] = entry.value;
        await HiveService.saveChildLocal(entry.key);
        await HiveService.saveScheduleLocal(entry.key.id, entry.value);
      }

      isOffline = false;
    } catch (e) {
      isOffline = true;
      final localChildren = await HiveService.loadChildrenLocal();
      children.clear();
      _schedules.clear();
      for (final child in localChildren) {
        children.add(child);
        _schedules[child.id] = await HiveService.loadScheduleLocal(child.id);
      }
    }

    notifyListeners();
  }

  /// Simple client-side search over whatever `children` is currently
  /// holding (parent's own kids, or an officer's assigned-post kids).
  List<ChildModel> searchChildren(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return children;
    return children.where((c) =>
        c.name.toLowerCase().contains(q) ||
        c.nameEn.toLowerCase().contains(q) ||
        c.id.toLowerCase().contains(q)).toList();
  }

  /// Fixes the "search ANY child by their short ID, even at a different
  /// health post than their home one" requirement. Looks the child up
  /// system-wide (NOT limited to the current officer/admin's own cached
  /// `children` list), then loads their schedule into the cache so the
  /// existing detail/mark-taken screens work on them normally.
  Future<ChildModel?> findChildByCode(String code) async {
    final snapshot = await _childrenCollection.where('childCode', isEqualTo: code.trim()).limit(1).get();
    if (snapshot.docs.isEmpty) return null;

    final child = ChildModel.fromMap(snapshot.docs.first.data() as Map<String, dynamic>);
    await ensureChildScheduleLoaded(child);
    return child;
  }

  /// System-wide NAME search (partial match, case-insensitive, matches
  /// either the Nepali or English name) - same "works from any health
  /// post" idea as findChildByCode, just for when the officer/admin only
  /// remembers a name like "ram"/"राम" instead of the 6-digit ID.
  /// Firestore has no native "contains" query, so at this app's scale
  /// (one district's worth of children) we fetch everyone once and filter
  /// client-side - simple and fast enough here. Returns up to 30 matches.
  Future<List<ChildModel>> searchChildrenByNameSystemWide(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final snapshot = await _childrenCollection.get();
    final matches = snapshot.docs
        .map((d) => ChildModel.fromMap(d.data() as Map<String, dynamic>))
        .where((c) => c.name.toLowerCase().contains(q) || c.nameEn.toLowerCase().contains(q))
        .take(30)
        .toList();

    for (final child in matches) {
      await ensureChildScheduleLoaded(child);
    }
    return matches;
  }

  /// Loads ONE child's schedule into the in-memory cache without wiping
  /// out whatever else is already cached (unlike `_loadChildrenByQuery`,
  /// which is meant for "load my whole assigned list"). Safe to call
  /// repeatedly - skips the fetch if already cached.
  Future<void> ensureChildScheduleLoaded(ChildModel child) async {
    if (_schedules.containsKey(child.id)) return;

    final dosesSnapshot = await _childrenCollection.doc(child.id).collection('doses').get();
    final schedule = dosesSnapshot.docs.map((d) => VaccineRecordModel.fromMap(d.data())).toList()
      ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

    _schedules[child.id] = schedule;
    if (!children.any((c) => c.id == child.id)) {
      children.add(child);
    }
    notifyListeners();
  }

  Future<void> syncPendingDoses() async {
    final pending = await HiveService.getPendingSyncs();
    for (final item in pending) {
      final childId = item['childId'] as String;
      final doseIndex = item['doseIndex'] as int;
      final schedule = _schedules[childId];
      if (schedule == null || doseIndex >= schedule.length) continue;

      try {
        final batch = FirebaseFirestore.instance.batch();
        final dosesRef = _childrenCollection.doc(childId).collection('doses');
        for (int i = doseIndex; i < schedule.length; i++) {
          final record = schedule[i];
          batch.set(dosesRef.doc('dose_${record.doseInfo.doseNumber}'), record.toMap());
        }
        await batch.commit();
        await HiveService.clearPendingSync(childId, doseIndex);
      } catch (e) {
        // Internet abhai chaina, next time try garne.
      }
    }
    isOffline = false;
    notifyListeners();
  }

  List<MapEntry<ChildModel, VaccineRecordModel>> get allUpcomingDoses {
    final List<MapEntry<ChildModel, VaccineRecordModel>> result = [];
    for (final child in children) {
      final next = ScheduleCalculator.getNextDose(_schedules[child.id] ?? []);
      if (next != null) result.add(MapEntry(child, next));
    }
    return result;
  }
}
