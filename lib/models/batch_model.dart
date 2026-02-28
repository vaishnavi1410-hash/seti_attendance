class Batch {
  final String id;
  final String name;
  final String time;
  final String courseName;
  final double? latitude;
  final double? longitude;
  final double? radius;

  Batch({
    required this.id,
    required this.name,
    required this.time,
    required this.courseName,
    this.latitude,
    this.longitude,
    this.radius,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'time': time,
      'courseName': courseName,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
    };
  }

  factory Batch.fromMap(Map<String, dynamic> map, String id) {
    return Batch(
      id: id,
      name: map['name'] ?? '',
      time: map['time'] ?? '',
      courseName: map['courseName'] ?? '',
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
      radius: map['radius'] != null ? (map['radius'] as num).toDouble() : null,
    );
  }
}
