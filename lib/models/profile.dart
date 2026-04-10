class Profile {
  final String id;
  final String fullName;
  final String email;
  final String role;
  final String status;
  final DateTime createdAt;

  final String regNumber;
  final String phoneNumber;

  // Supervisor
  final String? supervisorId;

  // Academic identity (IDs)
  final String? schoolId;
  final String? departmentId;
  final String? programId;
  final int? yearOfStudy;
  final int? currentSemester;

  // ⭐ Academic names (JOINED from DB)
  final String? schoolName;
  final String? departmentName;
  final String? programName;

  const Profile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    required this.regNumber,
    required this.phoneNumber,
    this.supervisorId,

    // Academic IDs
    this.schoolId,
    this.departmentId,
    this.programId,
    this.yearOfStudy,
    this.currentSemester,

    // Academic names
    this.schoolName,
    this.departmentName,
    this.programName,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    print("🔥 PROFILE FROM MAP INPUT: $map");
    return Profile(
      id: map['id'] as String,
      fullName: (map['full_name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: (map['role'] ?? 'student') as String,
      status: map['status'] ?? 'active',
      createdAt: map['created_at'] is String
          ? DateTime.parse(map['created_at'])
          : map['created_at'] as DateTime,


      regNumber: (map['reg_number'] ?? '') as String,
      phoneNumber: (map['phone_number'] ?? '') as String,

      supervisorId: map['supervisor_id'] as String?,

      // Academic IDs
      schoolId: map['school_id'] as String?,
      departmentId: map['department_id'] as String?,
      programId: map['program_id'] as String?,
      yearOfStudy: map['year_of_study'] == null
          ? null
          : (map['year_of_study'] as num).toInt(),

      currentSemester: map['current_semester'] == null
          ? null
          : (map['current_semester'] as num).toInt(),

      // ⭐ Academic names
      schoolName: map['schools']?['name'],
      departmentName: map['departments']?['name'],
      programName: map['programs']?['name'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role,
      'status': status,
      'created_at': createdAt.toIso8601String(),

      'reg_number': regNumber,
      'phone_number': phoneNumber,

      'supervisor_id': supervisorId,

      // Academic IDs
      'school_id': schoolId,
      'department_id': departmentId,
      'program_id': programId,
      'year_of_study': yearOfStudy,
      'current_semester': currentSemester,

      // Academic names (optional)
      'school_name': schoolName,
      'department_name': departmentName,
      'program_name': programName,
    };
  }
}
