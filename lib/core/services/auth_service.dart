// ============================================================================
// FILE: auth_service.dart
// PURPOSE: Centralizes all Firebase Auth + Firestore "users" collection
//          logic in one place: parent self-registration, login (any role),
//          password reset via a real email address, and admin-created
//          accounts for health officers / other admins.
//
//          ROLE MODEL:
//          - parent: self-registers via RegisterScreen with a real email.
//          - healthOfficer: account created ONLY by an admin (assigned to
//            one healthPostId at creation time).
//          - admin: account created ONLY by an existing admin (or via the
//            one-time bootstrap admin created directly in Firebase Console
//            per FIREBASE_SETUP_GUIDE.md).
// ============================================================================

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class AuthService {
  AuthService._();
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final CollectionReference _usersCol = FirebaseFirestore.instance.collection('users');

  // Bug 2: registration/staff-entry now accepts EITHER phone OR email, not
  // both mandatory. Firebase Auth (free tier, no billing/card needed)
  // still requires *some* email string to create an account though, so
  // when only a phone number was given we make up a private-looking
  // placeholder address on a domain we don't own/host mail for. It is
  // NEVER shown to the user and NEVER used to actually send mail - it's
  // purely so Firebase Auth has something to key the account on. Anywhere
  // we need to know "does this account have a real email we can message",
  // check UserModel.hasRealEmail instead of email.isNotEmpty.
  static const String _placeholderEmailDomain = 'no-email.childvaccine.local';

  static String _placeholderEmailFor(String phone) => '$phone@$_placeholderEmailDomain';

  static bool isPlaceholderEmail(String email) => email.endsWith('@$_placeholderEmailDomain');

  static String _randomPassword() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
    final rand = DateTime.now().microsecondsSinceEpoch;
    return List.generate(10, (i) => chars[(rand ~/ (i + 1) + i * 7) % chars.length]).join();
  }

  static User? get currentUser => _auth.currentUser;

  /// Parent self-registration. Creates the Firebase Auth account AND the
  /// matching Firestore users/{uid} profile document in one call.
  /// Bug 2: email and phone are now individually optional - at least one
  /// must be provided (enforced by the caller UI), and if email is blank
  /// we key the Firebase Auth account on a placeholder address built from
  /// the phone number instead.
  static Future<UserModel> registerParent({
    required String name,
    required String nameEn,
    required String email,
    required String phone,
    required String password,
  }) async {
    final hasRealEmail = email.trim().isNotEmpty;
    final authEmail = hasRealEmail ? email.trim() : _placeholderEmailFor(phone.trim());
    final credential = await _auth.createUserWithEmailAndPassword(email: authEmail, password: password);
    final uid = credential.user!.uid;

    final user = UserModel(
      uid: uid,
      name: name,
      nameEn: nameEn,
      email: authEmail,
      phone: phone,
      role: UserRole.parent,
      hasRealEmail: hasRealEmail,
    );
    await _usersCol.doc(uid).set(user.toMap()..addAll({'createdAt': FieldValue.serverTimestamp()}));
    return user;
  }

  /// Bug 2: look up an existing parent account by email and/or phone so a
  /// child added by staff/admin can be auto-linked to a parent who
  /// already has an account, instead of always creating a duplicate.
  /// Firestore doesn't support OR across two different fields in one
  /// query, so this runs two simple equality queries and merges results -
  /// still 100% within the free Spark plan (plain queries, no functions).
  static Future<UserModel?> findParentByEmailOrPhone({String? email, String? phone}) async {
    final trimmedEmail = email?.trim() ?? '';
    final trimmedPhone = phone?.trim() ?? '';
    if (trimmedEmail.isEmpty && trimmedPhone.isEmpty) return null;

    if (trimmedEmail.isNotEmpty) {
      final byEmail = await _usersCol.where('email', isEqualTo: trimmedEmail).where('role', isEqualTo: 'parent').limit(1).get();
      if (byEmail.docs.isNotEmpty) {
        return UserModel.fromMap(byEmail.docs.first.data() as Map<String, dynamic>);
      }
    }
    if (trimmedPhone.isNotEmpty) {
      final byPhone = await _usersCol.where('phone', isEqualTo: trimmedPhone).where('role', isEqualTo: 'parent').limit(1).get();
      if (byPhone.docs.isNotEmpty) {
        return UserModel.fromMap(byPhone.docs.first.data() as Map<String, dynamic>);
      }
    }
    return null;
  }

  /// Bug 2: called when staff/admin registers a child with a parent's
  /// email/phone. Three outcomes, all using only free Firebase Auth +
  /// Firestore (no Cloud Functions, no paid email service):
  ///  1. A parent account with that email or phone already exists ->
  ///     just return it (linkedExisting = true), nothing created/sent.
  ///  2. No match, but a real email was given -> create a brand-new
  ///     parent account with a random password, then immediately trigger
  ///     Firebase Auth's own (free, built-in) password-reset email so the
  ///     parent gets a link to set their own password. We never email a
  ///     raw generated password ourselves - Firebase doesn't let a client
  ///     app send arbitrary custom emails without a paid backend, and
  ///     mailing a plaintext password would be worse practice anyway.
  ///  3. No match, and only a phone was given (no email at all) -> we still
  ///     need *some* email to create the Firebase Auth account, so we use
  ///     a placeholder address and return the generated password directly
  ///     to the caller so the staff/officer can read it out to the parent
  ///     on the spot (shown in an on-screen dialog - see staff_add_child_screen).
  static Future<ParentLinkResult> createOrLinkParentForChild({
    required String name,
    String? email,
    String? phone,
  }) async {
    final existing = await findParentByEmailOrPhone(email: email, phone: phone);
    if (existing != null) {
      return ParentLinkResult(user: existing, linkedExisting: true);
    }

    final trimmedEmail = email?.trim() ?? '';
    final trimmedPhone = phone?.trim() ?? '';
    final hasRealEmail = trimmedEmail.isNotEmpty;
    final authEmail = hasRealEmail ? trimmedEmail : _placeholderEmailFor(trimmedPhone);
    final generatedPassword = _randomPassword();

    // Secondary app, same trick as adminCreateAccount - don't sign the
    // currently logged-in staff/officer/admin out of their own session.
    final secondaryApp = await Firebase.initializeApp(
      name: 'secondaryAuthApp_${DateTime.now().millisecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    try {
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(email: authEmail, password: generatedPassword);
      final uid = credential.user!.uid;

      final user = UserModel(
        uid: uid,
        name: name,
        nameEn: name,
        email: authEmail,
        phone: trimmedPhone,
        role: UserRole.parent,
        hasRealEmail: hasRealEmail,
      );
      await _usersCol.doc(uid).set(user.toMap()..addAll({'createdAt': FieldValue.serverTimestamp()}));

      if (hasRealEmail) {
        // Free, built-in Firebase Auth email - no card, no cloud function.
        await secondaryAuth.sendPasswordResetEmail(email: authEmail);
      }
      await secondaryAuth.signOut();

      return ParentLinkResult(
        user: user,
        linkedExisting: false,
        generatedPassword: hasRealEmail ? null : generatedPassword,
      );
    } finally {
      await secondaryApp.delete();
    }
  }

  /// Used by Admin to create a Health Officer or Admin account without
  /// signing the admin out. We use a SECONDARY temporary FirebaseApp
  /// instance so creating the new account doesn't replace the admin's own
  /// active session (a common gotcha with `createUserWithEmailAndPassword`,
  /// which normally signs in AS the newly-created user).
  static Future<UserModel> adminCreateAccount({
    required String name,
    required String nameEn,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? healthPostId,
    required String createdByAdminUid,
  }) async {
    // Secondary app so the currently signed-in admin stays logged in.
    final secondaryApp = await Firebase.initializeApp(
      name: 'secondaryAuthApp_${DateTime.now().millisecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    try {
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(email: email, password: password);
      final uid = credential.user!.uid;

      final user = UserModel(
        uid: uid,
        name: name,
        nameEn: nameEn,
        email: email,
        phone: phone,
        role: role,
        healthPostId: healthPostId,
        createdBy: createdByAdminUid,
      );
      await _usersCol.doc(uid).set(user.toMap()..addAll({'createdAt': FieldValue.serverTimestamp()}));
      await secondaryAuth.signOut();
      return user;
    } finally {
      await secondaryApp.delete();
    }
  }

  /// Login for ANY role. We look up the Firestore profile after auth
  /// succeeds so the ACTUAL stored role decides routing - not whichever
  /// button the person tapped on the role-select screen. This prevents a
  /// parent from accidentally landing on the officer dashboard just
  /// because they tapped the wrong card.
  static Future<UserModel> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final uid = credential.user!.uid;
    final doc = await _usersCol.doc(uid).get();
    if (!doc.exists) {
      await _auth.signOut();
      throw FirebaseAuthException(code: 'profile-missing', message: 'User profile not found');
    }
    final user = UserModel.fromMap(doc.data() as Map<String, dynamic>);
    if (!user.isActive) {
      await _auth.signOut();
      throw FirebaseAuthException(code: 'account-disabled', message: 'Account disabled');
    }
    return user;
  }

  static Future<UserModel?> fetchProfile(String uid) async {
    final doc = await _usersCol.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data() as Map<String, dynamic>);
  }

  static Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  static Future<void> logout() async {
    await _auth.signOut();
  }

  // -------------------- ADMIN: user management --------------------
  static Stream<List<UserModel>> watchUsersByRole(UserRole role) {
    return _usersCol.where('role', isEqualTo: userRoleToString(role)).snapshots().map(
          (snap) => snap.docs.map((d) => UserModel.fromMap(d.data() as Map<String, dynamic>)).toList(),
        );
  }

  static Future<void> setUserActive(String uid, bool isActive) async {
    await _usersCol.doc(uid).update({'isActive': isActive});
  }
}

/// Result of AuthService.createOrLinkParentForChild - see its doc comment
/// for the 3 possible outcomes (linked existing / created + emailed reset
/// link / created + password shown on-screen).
class ParentLinkResult {
  final UserModel user;
  final bool linkedExisting;
  final String? generatedPassword; // only set when there's no real email to send a reset link to
  ParentLinkResult({required this.user, required this.linkedExisting, this.generatedPassword});
}
