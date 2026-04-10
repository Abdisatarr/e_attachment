class ProgramModel {
  final String id;
  final String departmentId;
  final String name;
  final String level;

  ProgramModel({
    required this.id,
    required this.departmentId,
    required this.name,
    required this.level,
  });

  factory ProgramModel.fromMap(Map<String, dynamic> map) {
    return ProgramModel(
      id: map['id']?.toString() ?? '',
      departmentId: map['department_id']?.toString() ?? '',
      name: map['name'] ?? '',
      level: map['level'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'department_id': departmentId,
      'name': name,
      'level': level,
    };
  }

  ProgramModel copyWith({
    String? id,
    String? departmentId,
    String? name,
    String? level,
  }) {
    return ProgramModel(
      id: id ?? this.id,
      departmentId: departmentId ?? this.departmentId,
      name: name ?? this.name,
      level: level ?? this.level,
    );
  }
}
