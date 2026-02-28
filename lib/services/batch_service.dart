import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/batch_model.dart';

class BatchService {
  final CollectionReference _batchesCollection =
      FirebaseFirestore.instance.collection('batches');

  // Fetch batches for a specific course
  Stream<List<Batch>> getBatches(String courseName) {
    return _batchesCollection
        .where('courseName', isEqualTo: courseName)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Batch.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Add a new batch
  Future<void> addBatch(Batch batch) async {
    await _batchesCollection.add(batch.toMap());
  }

  // Delete a batch
  Future<void> deleteBatch(String batchId) async {
    await _batchesCollection.doc(batchId).delete();
  }

  // Update an existing batch
  Future<void> updateBatch(Batch batch) async {
    await _batchesCollection.doc(batch.id).update(batch.toMap());
  }

  // Get a single batch by name and course
  Future<Batch?> getBatchByName(String courseName, String batchName) async {
    final snapshot = await _batchesCollection
        .where('courseName', isEqualTo: courseName)
        .where('name', isEqualTo: batchName)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return Batch.fromMap(snapshot.docs.first.data() as Map<String, dynamic>, snapshot.docs.first.id);
  }
}
