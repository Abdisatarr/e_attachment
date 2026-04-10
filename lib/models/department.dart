class Department {
  final String id;
  final String schoolId;
  final String name;

  Department({
    required this.id,
    required this.schoolId,
    required this.name,
  });

  factory Department.fromMap(Map<String, dynamic> map) {
    return Department(
      id: map['id']?.toString() ?? '',
      schoolId: map['school_id']?.toString() ?? '',
      name: map['name'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'school_id': schoolId,
      'name': name,
    };
  }

  Department copyWith({
    String? id,
    String? schoolId,
    String? name,
  }) {
    return Department(
      id: id ?? this.id,
      schoolId: schoolId ?? this.schoolId,
      name: name ?? this.name,
    );
  }
}
