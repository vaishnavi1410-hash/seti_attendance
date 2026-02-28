import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/holiday_model.dart';

class HolidayService {
  final CollectionReference _holidayCollection =
      FirebaseFirestore.instance.collection('holidays');

  // Add a new holiday
  Future<void> addHoliday(Holiday holiday) async {
    await _holidayCollection.add(holiday.toMap());
  }

  // Get stream of holidays ordered by date
  Stream<List<Holiday>> getHolidays() {
    return _holidayCollection
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Holiday.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Get stream of recently added holidays (for notifications)
  Stream<List<Holiday>> getRecentHolidaysStream() {
    // Holidays added in the last 24 hours
    final oneDayAgo = DateTime.now().subtract(const Duration(days: 1));
    return _holidayCollection
        .where('createdAt', isGreaterThan: Timestamp.fromDate(oneDayAgo))
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Holiday.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }
}
