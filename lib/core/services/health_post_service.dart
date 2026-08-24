// ============================================================================
// FILE: health_post_service.dart
// PURPOSE: Firestore access for health posts (vaccination centers) and their
//          per-vaccine inventory subcollection. Used by Admin (create/manage
//          posts) and Health Officer (update own post's stock) and Parent
//          (Map screen: which nearby posts currently stock the vaccine my
//          child needs).
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/health_post_model.dart';
import '../constants/vaccine_schedule_data.dart';

class HealthPostService {
  HealthPostService._();
  static final CollectionReference _postsCol = FirebaseFirestore.instance.collection('healthPosts');

  static Future<void> createHealthPost(HealthPostModel post) async {
    await _postsCol.doc(post.id).set(post.toMap()..addAll({'createdAt': FieldValue.serverTimestamp()}));
    // Seed the inventory subcollection with every dose-visit at 0 stock so
    // the officer just has to update counts, not create rows.
    final batch = FirebaseFirestore.instance.batch();
    for (final dose in VaccineScheduleData.schedule) {
      batch.set(
        _postsCol.doc(post.id).collection('inventory').doc(dose.doseNumber),
        {'vaccineName': dose.vaccineName, 'stock': 0, 'updatedBy': post.createdBy},
      );
    }
    await batch.commit();
  }

  static Stream<List<HealthPostModel>> watchAllHealthPosts() {
    return _postsCol.snapshots().map(
          (snap) => snap.docs
              .map((d) => HealthPostModel.fromMap(d.data() as Map<String, dynamic>))
              .toList(),
        );
  }

  static Future<HealthPostModel?> getHealthPost(String id) async {
    final doc = await _postsCol.doc(id).get();
    if (!doc.exists) return null;
    return HealthPostModel.fromMap(doc.data() as Map<String, dynamic>);
  }

  static Stream<List<InventoryItemModel>> watchInventory(String healthPostId) {
    return _postsCol.doc(healthPostId).collection('inventory').snapshots().map(
          (snap) => snap.docs
              .map((d) => InventoryItemModel.fromMap(
                    {'vaccineName': d.data()['vaccineName'], 'stock': d.data()['stock'], 'updatedBy': d.data()['updatedBy']},
                  ))
              .toList(),
        );
  }

  /// doseNumber is used as the inventory document id (matches
  /// VaccineDoseInfo.doseNumber), so the parent Map filter and officer
  /// Inventory screen refer to the exact same "visit" bucket.
  static Future<void> updateStock(String healthPostId, String doseNumber, int newStock, String updatedByUid) async {
    await _postsCol.doc(healthPostId).collection('inventory').doc(doseNumber).set({
      'stock': newStock,
      'updatedBy': updatedByUid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// One-off read of a post's full inventory map (doseNumber -> stock),
  /// used by the parent Map screen filter without needing a live stream.
  static Future<Map<String, int>> getInventorySnapshot(String healthPostId) async {
    final snap = await _postsCol.doc(healthPostId).collection('inventory').get();
    return {for (final d in snap.docs) d.id: (d.data()['stock'] as num? ?? 0).toInt()};
  }
}
