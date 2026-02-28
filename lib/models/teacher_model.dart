class Teacher {
  final String id;
  final String name;
  final String email;
  final String password;
  final bool isTeacher;
  final bool isAdmin;

  Teacher({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.isTeacher = true,
    this.isAdmin = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'password': password,
      'isTeacher': isTeacher,
      'isAdmin': isAdmin,
    };
  }

  factory Teacher.fromMap(Map<String, dynamic> map, String documentId) {
    return Teacher(
      id: documentId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '',
      isTeacher: map['isTeacher'] ?? true,
      isAdmin: map['isAdmin'] ?? false,
    );
  }
}
