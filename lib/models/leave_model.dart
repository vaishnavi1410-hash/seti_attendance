import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequest {
  final String? id;
  final String studentId;
  final String studentName;
  final String courseName;
  final String batchName;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final DateTime appliedAt;

  LeaveRequest({
    this.id,
    required this.studentId,
    required this.studentName,
    required this.courseName,
    required this.batchName,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.appliedAt,
  });

  factory LeaveRequest.fromMap(Map<String, dynamic> data, String id) {
    return LeaveRequest(
      id: id,
      studentId: data['studentId'] ?? '',
      studentName: data['studentName'] ?? '',
      courseName: data['courseName'] ?? '',
      batchName: data['batchName'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      reason: data['reason'] ?? '',
      appliedAt: (data['appliedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'courseName': courseName,
      'batchName': batchName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'reason': reason,
      'appliedAt': Timestamp.fromDate(appliedAt),
    };
  }
}
