// ============================================================================
// FILE: child_model.dart
// PURPOSE: Defines the "shape" of a Child object used throughout the app.
//          This is a plain Dart model (no Firebase code yet) - when backend
//          is connected later, you will add fromMap()/toMap() methods here
//          to convert this object to/from a Firestore document.
// ============================================================================

class ChildModel {
  final String id;             // unique child id (UID) - currently generated locally
  final String name;           // child's full name (Nepali)
  final String nameEn;         // child's full name (English) - bilingual requirement
  final String gender;         // 'male' or 'female'
  final DateTime dateOfBirth;  // used to calculate every vaccine due date
  final String parentContact;  // phone number for SMS reminders
  final String address;        // used to suggest nearby health posts
  final String? photoUrl;      // optional profile photo (local asset path or network url later)
  final String parentId;       // links this child to the logged-in parent's UID
  final String? healthPostId;  // the assigned vaccination center for this child
  final String childCode;      // short, easy-to-type/read-aloud ID (e.g. "482913") -
                                // lets ANY health officer or admin look this child up
                                // directly, even if the child's "home" post is elsewhere
                                // (e.g. travelling, or visiting a different post that day)

  // -------------------- Government register fields --------------------
  // These match the official Nepal health post paper vaccination register
  // columns (सेवा दर्ता न., जाति कोड, आमा बुबाको नामथर, गाउ/टोल) so a
  // child's record can be viewed/exported in that exact familiar format -
  // see register_detail_view_screen.dart.
  final String serviceRegNo;    // सेवा दर्ता नं. (health post's own paper-register serial number)
  final String casteCode;       // जाति कोड
  final String parentsName;     // आमा बुबाको नामथर (mother & father's names, combined as one field like the paper register)
  final String tole;            // गाउ/टोल (village/tole - distinct from the fuller `address` field)
  final String remarks;         // कैफियत (free-text remarks column)

  // -------------------- Birth place --------------------
  // 'home' or 'hospital' - if 'hospital', birthHospitalName should be set.
  final String birthPlace;
  final String? birthHospitalName; // only relevant when birthPlace == 'hospital'

  const ChildModel({
    required this.id,
    required this.name,
    this.nameEn = '',
    required this.gender,
    required this.dateOfBirth,
    required this.parentContact,
    required this.address,
    this.photoUrl,
    this.parentId = '',
    this.healthPostId,
    this.childCode = '',
    this.serviceRegNo = '',
    this.casteCode = '',
    this.parentsName = '',
    this.tole = '',
    this.remarks = '',
    this.birthPlace = 'home',
    this.birthHospitalName,
  });

  // Helper: how many days old the child is today.
  // Used by ScheduleCalculator to figure out which doses are due/overdue.
  int get ageInDays => DateTime.now().difference(dateOfBirth).inDays;

  // Generates a short 6-digit code for a NEW child, easy to write on a
  // paper card / read aloud at a health post. Not cryptographically
  // unique, but collision odds are negligible at this app's scale (and
  // even in the rare case of a collision, the search screen shows the
  // matching child's name/photo for staff to visually confirm before
  // marking any dose - see search_child_by_code_screen.dart).
  static String generateChildCode() {
    final millis = DateTime.now().millisecondsSinceEpoch;
    return (100000 + (millis % 900000)).toString();
  }

  // Helper: human readable age e.g. "६ महिना" - simplified version for demo.
  String get ageLabelNepali {
    final months = (ageInDays / 30).floor();
    if (months < 1) return '${ageInDays} दिन';
    if (months < 24) return '$months महिना';
    final years = (months / 12).floor();
    return '$years वर्ष';
  }

  // -------------------- FIRESTORE CONVERSION --------------------
  // Converts this object into a plain Map<String,dynamic> - the only
  // format Firestore knows how to store. DateTime can't be saved directly
  // as a Dart object, so we convert it to an ISO8601 string (e.g.
  // "2026-06-20T00:00:00.000") which Firestore stores as plain text and
  // we parse back on the way out.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'nameEn': nameEn,
      'gender': gender,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'parentContact': parentContact,
      'address': address,
      'photoUrl': photoUrl,
      'parentId': parentId,
      'healthPostId': healthPostId,
      'childCode': childCode,
      'serviceRegNo': serviceRegNo,
      'casteCode': casteCode,
      'parentsName': parentsName,
      'tole': tole,
      'remarks': remarks,
      'birthPlace': birthPlace,
      'birthHospitalName': birthHospitalName,
    };
  }

  // Rebuilds a ChildModel from a Firestore document's data map. Used when
  // reading children back out of the database (e.g. for the Admin reports
  // screen, or when a parent re-opens the app after closing it).
  factory ChildModel.fromMap(Map<String, dynamic> map) {
    return ChildModel(
      id: map['id'] as String,
      name: map['name'] as String,
      nameEn: map['nameEn'] as String? ?? '',
      gender: map['gender'] as String,
      dateOfBirth: DateTime.parse(map['dateOfBirth'] as String),
      parentContact: map['parentContact'] as String,
      address: map['address'] as String,
      photoUrl: map['photoUrl'] as String?,
      parentId: map['parentId'] as String? ?? '',
      healthPostId: map['healthPostId'] as String?,
      childCode: map['childCode'] as String? ?? '',
      serviceRegNo: map['serviceRegNo'] as String? ?? '',
      casteCode: map['casteCode'] as String? ?? '',
      parentsName: map['parentsName'] as String? ?? '',
      tole: map['tole'] as String? ?? '',
      remarks: map['remarks'] as String? ?? '',
      birthPlace: map['birthPlace'] as String? ?? 'home',
      birthHospitalName: map['birthHospitalName'] as String?,
    );
  }
}
