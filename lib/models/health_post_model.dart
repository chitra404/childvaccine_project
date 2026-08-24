// ============================================================================
// FILE: health_post_model.dart
// PURPOSE: A vaccination center ("health post"), created only by an Admin.
//          Every health officer account is linked to exactly one post via
//          healthPostId, and every child is assigned to exactly one post.
//          The inventory subcollection (healthPosts/{id}/inventory) tracks
//          per-vaccine stock counts used by both the officer's Inventory
//          screen and the parent's Map screen filter.
// ============================================================================

class HealthPostModel {
  final String id;         // short readable ID, e.g. "HP-LTP-01" - set by admin
  final String name;       // Nepali name
  final String nameEn;     // English name
  final String address;    // free-text detail (tole/street) - full display address
  final double latitude;
  final double longitude;
  final String? phone;
  final String createdBy;  // admin uid
  final DateTime? createdAt;

  // -------------------- Structured location (Bug 3) --------------------
  // Lets the province -> district -> municipality -> ward cascading
  // picker (see nepal_geography.dart) filter health posts to just the
  // ones in the parent's/staff's selected ward, instead of showing every
  // post in the country in one long list.
  final String province;
  final String district;
  final String municipality;   // नगरपालिका / गाउँपालिका name (free text)
  final int? ward;

  const HealthPostModel({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.phone,
    required this.createdBy,
    this.createdAt,
    this.province = '',
    this.district = '',
    this.municipality = '',
    this.ward,
  });

  // Full, human-readable location string built from the structured
  // fields, falling back to the plain `address` field for older posts
  // that were created before Bug 3 (so nothing breaks for existing data).
  String get fullLocationLabel {
    final parts = <String>[
      if (ward != null) 'वार्ड नं. $ward',
      if (municipality.isNotEmpty) municipality,
      if (district.isNotEmpty) district,
      if (province.isNotEmpty) province,
    ];
    if (parts.isEmpty) return address;
    return '${address.isNotEmpty ? '$address, ' : ''}${parts.join(', ')}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'nameEn': nameEn,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'createdBy': createdBy,
      'province': province,
      'district': district,
      'municipality': municipality,
      'ward': ward,
    };
  }

  factory HealthPostModel.fromMap(Map<String, dynamic> map, {DateTime? createdAt}) {
    return HealthPostModel(
      id: map['id'] as String,
      name: map['name'] as String,
      nameEn: map['nameEn'] as String? ?? map['name'] as String,
      address: map['address'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      phone: map['phone'] as String?,
      createdBy: map['createdBy'] as String? ?? '',
      createdAt: createdAt,
      province: map['province'] as String? ?? '',
      district: map['district'] as String? ?? '',
      municipality: map['municipality'] as String? ?? '',
      ward: (map['ward'] as num?)?.toInt(),
    );
  }
}

/// One row inside healthPosts/{id}/inventory/{vaccineKey}.
/// vaccineKey matches VaccineScheduleData dose vaccine names so the Map
/// screen filter and Inventory screen speak the same vocabulary.
class InventoryItemModel {
  final String vaccineName;   // e.g. "BCG", "OPV", "DPT-HepB-Hib (Pentavalent)"
  final int stock;
  final DateTime? updatedAt;
  final String? updatedBy;

  const InventoryItemModel({
    required this.vaccineName,
    required this.stock,
    this.updatedAt,
    this.updatedBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'vaccineName': vaccineName,
      'stock': stock,
      'updatedBy': updatedBy,
    };
  }

  factory InventoryItemModel.fromMap(Map<String, dynamic> map, {DateTime? updatedAt}) {
    return InventoryItemModel(
      vaccineName: map['vaccineName'] as String,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      updatedAt: updatedAt,
      updatedBy: map['updatedBy'] as String?,
    );
  }
}
