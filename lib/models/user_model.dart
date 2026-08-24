// ============================================================================
// FILE: user_model.dart
// PURPOSE: Represents any logged-in account in the system. Three roles share
//          this one model: parent (self-registers), healthOfficer and admin
//          (accounts are created BY an admin, never self-registered) - this
//          matches the requirement that health post IDs and officer/admin
//          accounts are provisioned centrally by the super-user (admin).
// ============================================================================

enum UserRole { parent, healthOfficer, admin }

UserRole userRoleFromString(String value) {
  switch (value) {
    case 'admin':
      return UserRole.admin;
    case 'healthOfficer':
      return UserRole.healthOfficer;
    case 'parent':
    default:
      return UserRole.parent;
  }
}

String userRoleToString(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return 'admin';
    case UserRole.healthOfficer:
      return 'healthOfficer';
    case UserRole.parent:
      return 'parent';
  }
}

class UserModel {
  final String uid;
  final String name;        // Nepali display name
  final String nameEn;      // English name (bilingual requirement)
  final String email;
  final String phone;
  final UserRole role;
  final String? healthPostId; // only set when role == healthOfficer
  final bool isActive;        // admin can deactivate an account instead of deleting it
  final String? createdBy;    // uid of the admin who created this account (officer/admin accounts)
  // Bug 2: false when `email` is actually a generated placeholder address
  // (account was created from a phone-only registration/child entry) -
  // used to hide/disable "send password reset email" UI for such accounts
  // since nothing would ever arrive.
  final bool hasRealEmail;

  const UserModel({
    required this.uid,
    required this.name,
    required this.nameEn,
    required this.email,
    required this.phone,
    required this.role,
    this.healthPostId,
    this.isActive = true,
    this.createdBy,
    this.hasRealEmail = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'nameEn': nameEn,
      'email': email,
      'phone': phone,
      'role': userRoleToString(role),
      'healthPostId': healthPostId,
      'isActive': isActive,
      'createdBy': createdBy,
      'hasRealEmail': hasRealEmail,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      nameEn: map['nameEn'] as String? ?? (map['name'] as String? ?? ''),
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: userRoleFromString(map['role'] as String? ?? 'parent'),
      healthPostId: map['healthPostId'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      createdBy: map['createdBy'] as String?,
      hasRealEmail: map['hasRealEmail'] as bool? ?? true,
    );
  }

  UserModel copyWith({bool? isActive, String? healthPostId}) {
    return UserModel(
      uid: uid,
      name: name,
      nameEn: nameEn,
      email: email,
      phone: phone,
      role: role,
      healthPostId: healthPostId ?? this.healthPostId,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy,
      hasRealEmail: hasRealEmail,
    );
  }
}
