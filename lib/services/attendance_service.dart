import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/attendance_record.dart';
import '../models/batch_session.dart';

class AttendanceService {
  final CollectionReference attendanceCollection =
      FirebaseFirestore.instance.collection('attendance');
  final CollectionReference sessionsCollection =
      FirebaseFirestore.instance.collection('batch_sessions');

  // Helper to get today's date formatted as YYYY-MM-DD
  String getTodayDate() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  // Update or create Topic for a batch session
  Future<void> updateBatchTopic({
    required String courseName,
    required String batchName,
    required String topicName,
  }) async {
    final today = getTodayDate();
    final sessionQuery = await sessionsCollection
        .where('courseName', isEqualTo: courseName)
        .where('batchName', isEqualTo: batchName)
        .where('date', isEqualTo: today)
        .limit(1)
        .get();

    if (sessionQuery.docs.isNotEmpty) {
      await sessionsCollection.doc(sessionQuery.docs.first.id).update({
        'topicName': topicName,
      });
    } else {
      final newSession = BatchSession(
        id: '',
        courseName: courseName,
        batchName: batchName,
        date: today,
        topicName: topicName,
      );
      await sessionsCollection.add(newSession.toMap());
    }
  }

  // Get stream for current batch session
  Stream<BatchSession?> getBatchSessionStream(String courseName, String batchName) {
    final today = getTodayDate();
    return sessionsCollection
        .where('courseName', isEqualTo: courseName)
        .where('batchName', isEqualTo: batchName)
        .where('date', isEqualTo: today)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return BatchSession.fromMap(
        snapshot.docs.first.data() as Map<String, dynamic>,
        snapshot.docs.first.id,
      );
    });
  }

  // Mark In-Time
  Future<void> markIn({
    required String studentId,
    required String studentName,
    String? studentRollNumber, // Added this
    required String courseName,
    required String batchName,
  }) async {
    final today = getTodayDate();
  
    // Check if already marked in to prevent duplicates (optional but good practice)
    final existingParams = await attendanceCollection
        .where('studentId', isEqualTo: studentId)
        .where('date', isEqualTo: today)
        .where('batchName', isEqualTo: batchName)
        .limit(1)
        .get();
      
    if (existingParams.docs.isNotEmpty) {
      if (kDebugMode) {
        print("Already marked in for today.");
      }
      return; 
    }
  
    final newRecord = AttendanceRecord(
      studentId: studentId,
      studentName: studentName,
      studentRollNumber: studentRollNumber, // Pass it here
      courseName: courseName,
      batchName: batchName,
      date: today,
      inTime: DateTime.now(),
      outTime: null,
    );

    await attendanceCollection.add(newRecord.toMap());
  }
  // Mark Out-Time with Student Feedback
  Future<void> markOut({
    required String studentId,
    required String batchName,
    String? facultyInTime,
    String? facultyOutTime,
    String? sessionTopic,
    String? facultyCooperation,
    String? topicExplanation,
    String? topicNotes,
    bool? dressCodeCompliance,
    bool? idCardCompliance,
    bool? mobileUsageCompliance,
  }) async {
    final today = getTodayDate();

    // Find the record for today
    final querySnapshot = await attendanceCollection
        .where('studentId', isEqualTo: studentId)
        .where('date', isEqualTo: today)
        .where('batchName', isEqualTo: batchName)
        .limit(1)
        .get();
      
    if (querySnapshot.docs.isEmpty) {
      throw Exception("No In-Time record found for today.");
    }

    final docId = querySnapshot.docs.first.id;
  
    await attendanceCollection.doc(docId).update({
      'outTime': Timestamp.now(),
      'facultyInTime': facultyInTime,
      'facultyOutTime': facultyOutTime,
      'sessionTopic': sessionTopic,
      'facultyCooperation': facultyCooperation,
      'topicExplanation': topicExplanation,
      'topicNotes': topicNotes,
      'dressCodeCompliance': dressCodeCompliance,
      'idCardCompliance': idCardCompliance,
      'mobileUsageCompliance': mobileUsageCompliance,
    });
  }

  // Get today's record to check status
  Stream<AttendanceRecord?> getTodayRecordStream(String studentId, String batchName) {
    final today = getTodayDate();
    return attendanceCollection
        .where('studentId', isEqualTo: studentId)
        .where('date', isEqualTo: today)
        .where('batchName', isEqualTo: batchName)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return null;
      }
      return AttendanceRecord.fromMap(
        snapshot.docs.first.data() as Map<String, dynamic>,
        snapshot.docs.first.id,
      );
    });
  }

  // Get all attendance for a batch for today (For Teacher)
  Stream<List<AttendanceRecord>> getAttendanceForBatch(String batchName) {
    final today = getTodayDate();
    return attendanceCollection
        .where('date', isEqualTo: today)
        .where('batchName', isEqualTo: batchName)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return AttendanceRecord.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }
  // Get all attendance for a student (History for Report)
  Stream<List<AttendanceRecord>> getStudentHistory(String studentId, String courseName) {
    return attendanceCollection
        .where('studentId', isEqualTo: studentId)
        .where('courseName', isEqualTo: courseName)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return AttendanceRecord.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  }

  // Get all attendance for a batch for a specific month
  Future<List<AttendanceRecord>> getBatchMonthlyAttendance(String batchName, DateTime month) async {
    // Use simple query and filter in-memory to avoid index errors
    final querySnapshot = await attendanceCollection
        .where('batchName', isEqualTo: batchName)
        .get();

    final startStr = "${month.year}-${month.month.toString().padLeft(2, '0')}-01";
    final nextMonth = DateTime(month.year, month.month + 1, 1);
    final endOfMonth = nextMonth.subtract(const Duration(days: 1));
    final endStr = "${endOfMonth.year}-${endOfMonth.month.toString().padLeft(2, '0')}-${endOfMonth.day.toString().padLeft(2, '0')}";

    return querySnapshot.docs
        .map((doc) => AttendanceRecord.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .where((record) => record.date.compareTo(startStr) >= 0 && record.date.compareTo(endStr) <= 0)
        .toList();
  }
}
