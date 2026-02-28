import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceRecord {
  final String? id;
  final String studentId;
  final String studentName;
  final String? studentRollNumber; // Added this
  final String courseName;
  final String batchName;
  final String date; // YYYY-MM-DD
  final DateTime? inTime;
  final DateTime? outTime;

  // Feedback and Compliance Fields
  final String? facultyInTime;
  final String? facultyOutTime;
  final String? sessionTopic;
  final String? facultyCooperation;
  final String? topicExplanation;
  final String? topicNotes;
  final bool? dressCodeCompliance;
  final bool? idCardCompliance;
  final bool? mobileUsageCompliance;

  AttendanceRecord({
    this.id,
    required this.studentId,
    required this.studentName,
    this.studentRollNumber,
    required this.courseName,
    required this.batchName,
    required this.date,
    this.inTime,
    this.outTime,
    this.facultyInTime,
    this.facultyOutTime,
    this.sessionTopic,
    this.facultyCooperation,
    this.topicExplanation,
    this.topicNotes,
    this.dressCodeCompliance,
    this.idCardCompliance,
    this.mobileUsageCompliance,
  });

  bool get isPresent => inTime != null;

  factory AttendanceRecord.fromMap(Map<String, dynamic> data, String id) {
    return AttendanceRecord(
      id: id,
      studentId: data['studentId'] ?? '',
      studentName: data['studentName'] ?? '',
      studentRollNumber: data['studentRollNumber'],
      courseName: data['courseName'] ?? '',
      batchName: data['batchName'] ?? '',
      date: data['date'] ?? '',
      inTime: (data['inTime'] as Timestamp?)?.toDate(),
      outTime: (data['outTime'] as Timestamp?)?.toDate(),
      facultyInTime: data['facultyInTime'],
      facultyOutTime: data['facultyOutTime'],
      sessionTopic: data['sessionTopic'],
      facultyCooperation: data['facultyCooperation'],
      topicExplanation: data['topicExplanation'],
      topicNotes: data['topicNotes'],
      dressCodeCompliance: data['dressCodeCompliance'],
      idCardCompliance: data['idCardCompliance'],
      mobileUsageCompliance: data['mobileUsageCompliance'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'studentRollNumber': studentRollNumber,
      'courseName': courseName,
      'batchName': batchName,
      'date': date,
      'inTime': inTime != null ? Timestamp.fromDate(inTime!) : null,
      'outTime': outTime != null ? Timestamp.fromDate(outTime!) : null,
      'facultyInTime': facultyInTime,
      'facultyOutTime': facultyOutTime,
      'sessionTopic': sessionTopic,
      'facultyCooperation': facultyCooperation,
      'topicExplanation': topicExplanation,
      'topicNotes': topicNotes,
      'dressCodeCompliance': dressCodeCompliance,
      'idCardCompliance': idCardCompliance,
      'mobileUsageCompliance': mobileUsageCompliance,
    };
  }
}
