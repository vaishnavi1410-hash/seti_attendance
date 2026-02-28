class BatchSession {
  final String id;
  final String courseName;
  final String batchName;
  final String date;
  final String topicName;

  BatchSession({
    required this.id,
    required this.courseName,
    required this.batchName,
    required this.date,
    required this.topicName,
  });

  factory BatchSession.fromMap(Map<String, dynamic> data, String id) {
    return BatchSession(
      id: id,
      courseName: data['courseName'] ?? '',
      batchName: data['batchName'] ?? '',
      date: data['date'] ?? '',
      topicName: data['topicName'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseName': courseName,
      'batchName': batchName,
      'date': date,
      'topicName': topicName,
    };
  }
}
