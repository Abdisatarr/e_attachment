class School {
  final String id;
  final String name;

  School({
    required this.id,
    required this.name,
  });

  factory School.fromMap(Map<String, dynamic> map) {
    return School(
      id: map['id']?.toString() ?? '',
      name: map['name'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  School copyWith({
    String? id,
    String? name,
  }) {
    return School(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }
}
