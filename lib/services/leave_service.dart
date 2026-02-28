import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leave_model.dart';

class LeaveService {
  final CollectionReference leaveCollection =
      FirebaseFirestore.instance.collection('leaves');

  // Apply for leave
  Future<void> applyLeave(LeaveRequest request) async {
    await leaveCollection.add(request.toMap());
  }

  // Get leaves for a specific student
  Stream<List<LeaveRequest>> getStudentLeaves(String studentId) {
    return leaveCollection
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) {
      final leaves = snapshot.docs.map((doc) {
        return LeaveRequest.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
      
      // Sort in-memory to avoid index requirements for where + orderBy
      leaves.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return leaves;
    });
  }

  // Get all leaves for a batch (for teachers)
  Stream<List<LeaveRequest>> getAllLeavesForBatch(String batchName) {
    return leaveCollection
        .where('batchName', isEqualTo: batchName)
        .snapshots()
        .map((snapshot) {
      final leaves = snapshot.docs.map((doc) {
        return LeaveRequest.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
      
      // Sort in-memory to avoid index requirements for where + orderBy
      leaves.sort((a, b) => b.appliedAt.compareTo(a.appliedAt));
      return leaves;
    });
  }

  // Get all leaves for a batch for a specific month
  Future<List<LeaveRequest>> getBatchMonthlyLeaves(String batchName, DateTime month) async {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final nextMonth = DateTime(month.year, month.month + 1, 1);
    
    // Fetch all leaves for the batch and filter in-memory to avoid complex indexing requirements
    // for multiple range filters (startDate and endDate).
    final snapshot = await leaveCollection
        .where('batchName', isEqualTo: batchName)
        .get();

    return snapshot.docs
        .map((doc) => LeaveRequest.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .where((leave) {
          // Check if leaf overlaps with the month: 
          // (leave starts before next month) AND (leave ends on or after start of month)
          return leave.startDate.isBefore(nextMonth) && 
                 (leave.endDate.isAtSameMomentAs(startOfMonth) || leave.endDate.isAfter(startOfMonth));
        })
        .toList();
  }
}
