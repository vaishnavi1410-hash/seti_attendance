import 'package:cloud_firestore/cloud_firestore.dart';

class FollowupContact {
  final String id;
  final String name;
  final String phoneNumber;
  final String? courseOfInterest;
  final String remarks;
  final DateTime? lastContacted;
  final String status; // 'Pending', 'Interested', 'Not Interested', 'Call Again', 'Converted'
  final DateTime createdAt;

  FollowupContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.courseOfInterest,
    required this.remarks,
    this.lastContacted,
    this.status = 'Pending',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phoneNumber': phoneNumber,
      'courseOfInterest': courseOfInterest,
      'remarks': remarks,
      'lastContacted': lastContacted != null ? Timestamp.fromDate(lastContacted!) : null,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory FollowupContact.fromMap(Map<String, dynamic> map, String documentId) {
    return FollowupContact(
      id: documentId,
      name: map['name'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      courseOfInterest: map['courseOfInterest'],
      remarks: map['remarks'] ?? '',
      lastContacted: (map['lastContacted'] as Timestamp?)?.toDate(),
      status: map['status'] ?? 'Pending',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
