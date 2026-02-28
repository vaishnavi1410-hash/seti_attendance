import 'package:cloud_firestore/cloud_firestore.dart';

class Holiday {
  final String id;
  final String title;
  final DateTime date;
  final String description;
  final String addedBy;
  final DateTime createdAt;

  Holiday({
    required this.id,
    required this.title,
    required this.date,
    required this.description,
    required this.addedBy,
    required this.createdAt,
  });

  factory Holiday.fromMap(Map<String, dynamic> data, String id) {
    return Holiday(
      id: id,
      title: data['title'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      description: data['description'] ?? '',
      addedBy: data['addedBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'date': Timestamp.fromDate(date),
      'description': description,
      'addedBy': addedBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
