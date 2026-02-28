import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentRecord {
  final String id;
  final String studentId;
  final double amount;
  final DateTime date;
  final String paymentMethod;
  final String remarks;

  PaymentRecord({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.date,
    required this.paymentMethod,
    this.remarks = '',
  });

  factory PaymentRecord.fromMap(Map<String, dynamic> data, String id) {
    return PaymentRecord(
      id: id,
      studentId: data['studentId'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      date: (data['date'] as Timestamp).toDate(),
      paymentMethod: data['paymentMethod'] ?? '',
      remarks: data['remarks'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'paymentMethod': paymentMethod,
      'remarks': remarks,
    };
  }
}
