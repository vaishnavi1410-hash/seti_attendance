import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/teacher_model.dart';

class TeacherService {
  final CollectionReference _teachersCollection =
      FirebaseFirestore.instance.collection('teachers');

  // Fetch all teachers
  Stream<List<Teacher>> getTeachers() {
    return _teachersCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Teacher.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Add a new teacher
  Future<void> addTeacher(Teacher teacher) async {
    await _teachersCollection.add(teacher.toMap());
  }

  // Delete a teacher
  Future<void> deleteTeacher(String teacherId) async {
    await _teachersCollection.doc(teacherId).delete();
  }
}
