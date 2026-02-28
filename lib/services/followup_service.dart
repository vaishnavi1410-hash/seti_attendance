import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/followup_model.dart';

class FollowupService {
  final CollectionReference _followupCollection =
      FirebaseFirestore.instance.collection('followups');

  // Fetch all followups ordered by creation date
  Stream<List<FollowupContact>> getFollowups() {
    return _followupCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return FollowupContact.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Add a new followup contact
  Future<void> addFollowup(FollowupContact contact) async {
    await _followupCollection.add(contact.toMap());
  }

  // Update a followup contact (e.g., after a call)
  Future<void> updateFollowup(FollowupContact contact) async {
    await _followupCollection.doc(contact.id).update(contact.toMap());
  }

  // Log a call with new remarks and status
  Future<void> logCall({
    required String id,
    required String newRemarks,
    required String newStatus,
  }) async {
    await _followupCollection.doc(id).update({
      'remarks': newRemarks,
      'status': newStatus,
      'lastContacted': FieldValue.serverTimestamp(),
    });
  }

  // Delete a followup contact
  Future<void> deleteFollowup(String id) async {
    await _followupCollection.doc(id).delete();
  }
}
