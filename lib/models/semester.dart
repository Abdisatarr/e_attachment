class Semester {
  final String id; // changed from int to String
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final bool registrationOpen;

  Semester({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.registrationOpen,
  });

  factory Semester.fromJson(Map<String, dynamic> json) {
    return Semester(
      id: json['id'].toString(), // always convert to String
      name: json['name'],
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      registrationOpen: json['registration_open'] ?? false,
    );
  }

  Semester copyWith({
    String? id,
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    bool? registrationOpen,
  }) {
    return Semester(
      id: id ?? this.id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      registrationOpen: registrationOpen ?? this.registrationOpen,
    );
  }
}
