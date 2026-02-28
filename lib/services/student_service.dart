import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/student_model.dart';
import '../models/payment_record.dart';

class StudentService {
  final CollectionReference _studentsCollection =
      FirebaseFirestore.instance.collection('students');
  final CollectionReference _paymentsCollection =
      FirebaseFirestore.instance.collection('payments');

  // Fetch students from Firestore for a specific batch and course
  Stream<List<Student>> getStudents(String courseName, String batchName) {
    return _studentsCollection
        .where('courseName', isEqualTo: courseName)
        .where('batchName', isEqualTo: batchName)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Student.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Get students as a Future for reporting
  Future<List<Student>> getStudentsByBatch(String courseName, String batchName) async {
    final snapshot = await _studentsCollection
        .where('courseName', isEqualTo: courseName)
        .where('batchName', isEqualTo: batchName)
        .get();
    return snapshot.docs.map((doc) {
      return Student.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // Add a new student to Firestore
  Future<void> addStudent(Student student) async {
    // Note: We ignore the ID in the student object because Firestore generates it
    await _studentsCollection.add(student.toMap());
  }

  // Record a payment installment
  Future<void> addPayment({
    required String studentId,
    required double amount,
    required String method,
    required String remarks,
  }) async {
    final batch = FirebaseFirestore.instance.batch();

    // 1. Create payment record
    final newPaymentRef = _paymentsCollection.doc();
    final paymentData = PaymentRecord(
      id: '',
      studentId: studentId,
      amount: amount,
      date: DateTime.now(),
      paymentMethod: method,
      remarks: remarks,
    ).toMap();
    batch.set(newPaymentRef, paymentData);

    // 2. Update student's remaining fees and last update date
    final studentRef = _studentsCollection.doc(studentId);
    batch.update(studentRef, {
      'remainingFees': FieldValue.increment(-amount),
      'lastFeeUpdate': Timestamp.fromDate(DateTime.now()),
    });

    await batch.commit();
  }

  // Get payment history for a student
  Stream<List<PaymentRecord>> getPaymentsForStudent(String studentId) {
    return _paymentsCollection
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) {
      final payments = snapshot.docs.map((doc) {
        return PaymentRecord.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
      
      // Sort in-memory to avoid index requirements for where + orderBy
      payments.sort((a, b) => b.date.compareTo(a.date));
      return payments;
    });
  }
}
