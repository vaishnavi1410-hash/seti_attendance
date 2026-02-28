import 'package:cloud_firestore/cloud_firestore.dart';

class Student {
  final String id;
  final String name;
  final String rollNumber;
  final String batchName;
  final String courseName;
  final String email;
  final String password;
  final double remainingFees; // Added this
  final double totalFees; // Added this
  final DateTime? lastFeeUpdate; // Added this

  Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.batchName,
    required this.courseName,
    required this.email,
    required this.password,
    this.remainingFees = 0.0,
    this.totalFees = 0.0,
    this.lastFeeUpdate,
  });

  factory Student.fromMap(Map<String, dynamic> data, String id) {
    return Student(
      id: id,
      name: data['name'] ?? '',
      rollNumber: data['rollNumber'] ?? '',
      batchName: data['batchName'] ?? '',
      courseName: data['courseName'] ?? '',
      email: data['email'] ?? '',
      password: data['password'] ?? '',
      remainingFees: (data['remainingFees'] ?? 0.0).toDouble(),
      totalFees: (data['totalFees'] ?? 0.0).toDouble(),
      lastFeeUpdate: data['lastFeeUpdate'] != null ? (data['lastFeeUpdate'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'rollNumber': rollNumber,
      'batchName': batchName,
      'courseName': courseName,
      'email': email,
      'password': password,
      'remainingFees': remainingFees,
      'totalFees': totalFees,
      'lastFeeUpdate': lastFeeUpdate != null ? Timestamp.fromDate(lastFeeUpdate!) : null,
    };
  }
}
