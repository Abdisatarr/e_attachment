class EligibleStudent {
  final String? id;          // Supabase auto-generates this
  final String regNumber;
  final String fullName;
  final String email;

  EligibleStudent({
    this.id,
    required this.regNumber,
    required this.fullName,
    required this.email,
  });

  factory EligibleStudent.fromJson(Map<String, dynamic> json) {
    return EligibleStudent(
      id: json['id'],
      regNumber: json['reg_number'],
      fullName: json['full_name'],
      email: json['email'],
    );
  }

  // Used when uploading to database
  Map<String, dynamic> toJson(int semesterId) {
    return {
      'semester_id': semesterId,
      'reg_number': regNumber,
      'full_name': fullName,
      'email': email,
    };
  }
}
