import 'package:supabase_flutter/supabase_flutter.dart';

class SupervisorService {
  final supabase = Supabase.instance.client;

  // ---------------------------------------------------------
  // GET ACTIVE ATTACHMENT SEMESTER ID
  // ---------------------------------------------------------
  Future<String?> _getActiveAttachmentSemesterId() async {
    final active = await supabase
        .from('attachment_semesters')
        .select()
        .eq('is_active', true)
        .maybeSingle();

    return active?['id'];
  }

  // ---------------------------------------------------------
  // GET STUDENTS ASSIGNED TO THIS SUPERVISOR
  // ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> getAssignedStudents(String supervisorId) async {
    try {
      final semesterId = await _getActiveAttachmentSemesterId();
      if (semesterId == null) return [];

      final result = await supabase
          .from('student_attachments')
          .select('''
            id,
            student_id,
            supervisor_id,
            supervised,
            marks_awarded,
            attachment_semester_id,
      
            profiles:profiles!student_attachments_student_id_fkey (
              id,
              full_name,
              reg_number,
              phone_number,
              year_of_study,
              current_semester,
              school_id,
              department_id,
              program_id,
              schools:schools!profiles_school_id_fkey(name),
              departments:departments!profiles_department_id_fkey(name),
              programs:programs!profiles_program_id_fkey(name)
            )
          ''')
          .eq('supervisor_id', supervisorId)
          .eq('attachment_semester_id', semesterId);

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      throw Exception("Failed to fetch assigned students: $e");
    }
  }

  // ---------------------------------------------------------
  // MARK SUPERVISED
  // ---------------------------------------------------------
  Future<void> markSupervised(String studentId) async {
    try {
      final semesterId = await _getActiveAttachmentSemesterId();
      if (semesterId == null) return;

      await supabase
          .from('student_attachments')
          .update({'supervised': true})
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId);
    } catch (e) {
      throw Exception("Failed to mark supervised: $e");
    }
  }

  // ---------------------------------------------------------
  // MARK MARKS AWARDED
  // ---------------------------------------------------------
  Future<void> markMarksAwarded(String studentId) async {
    try {
      final semesterId = await _getActiveAttachmentSemesterId();
      if (semesterId == null) return;

      await supabase
          .from('student_attachments')
          .update({'marks_awarded': true})
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId);
    } catch (e) {
      throw Exception("Failed to award marks: $e");
    }
  }

  // ---------------------------------------------------------
  // GET WEEKLY CHECK-INS FOR A STUDENT
  // ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> getWeeklyCheckIns(String studentId) async {
    try {
      final result = await supabase
          .from('weekly_checkins')
          .select()
          .eq('student_id', studentId)
          .order('week_number', ascending: true);

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      throw Exception("Failed to fetch weekly check-ins: $e");
    }
  }

  // ---------------------------------------------------------
  // STUDENTS WHO CHECKED IN THIS WEEK
  // ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> getStudentsCheckedInThisWeek(
      String supervisorId, int weekNumber) async {
    try {
      final semesterId = await _getActiveAttachmentSemesterId();
      if (semesterId == null) return [];

      final checkins = await supabase
          .from('weekly_checkins')
          .select('student_id')
          .eq('week_number', weekNumber);

      final checkedIds = checkins.map((c) => c['student_id']).toList();
      if (checkedIds.isEmpty) return [];

      final students = await supabase
          .from('student_attachments')
          .select('''
            id,
            student_id,
            supervisor_id,
            supervised,
            profiles:profiles!student_attachments_student_id_fkey (
              id,
              full_name,
              reg_number,
              phone_number,
              school_id,
              department_id,
              program_id,
              year_of_study,
              current_semester
            )
          ''')
          .eq('supervisor_id', supervisorId)
          .eq('attachment_semester_id', semesterId)
          .inFilter('student_id', checkedIds);

      return List<Map<String, dynamic>>.from(students);
    } catch (e) {
      throw Exception("Failed to fetch checked-in students: $e");
    }
  }

  // ---------------------------------------------------------
  // STUDENTS WHO DID NOT CHECK IN THIS WEEK
  // ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> getStudentsNotCheckedInThisWeek(
      String supervisorId, int weekNumber) async {
    try {
      final assigned = await getAssignedStudents(supervisorId);

      final checkins = await supabase
          .from('weekly_checkins')
          .select('student_id')
          .eq('week_number', weekNumber);

      final checkedIds = checkins.map((c) => c['student_id']).toList();

      return assigned
          .where((s) => !checkedIds.contains(s['student_id']))
          .toList();
    } catch (e) {
      throw Exception("Failed to fetch non-check-ins: $e");
    }
  }

  // ---------------------------------------------------------
  // NOTIFICATIONS
  // ---------------------------------------------------------
  Future<void> createNotification({
    required String targetUserId,
    required String message,
  }) async {
    try {
      await supabase.from('notifications').insert({
        'target_user_id': targetUserId,
        'message': message,
        'read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception("Failed to create notification: $e");
    }
  }

  Future<List<Map<String, dynamic>>> getNotifications(String supervisorId) async {
    try {
      final result = await supabase
          .from('notifications')
          .select('id, message, read, created_at')
          .eq('target_user_id', supervisorId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      throw Exception("Failed to fetch notifications: $e");
    }
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await supabase
          .from('notifications')
          .update({'read': true})
          .eq('id', id);
    } catch (e) {
      throw Exception("Failed to mark notification as read: $e");
    }
  }

  // ---------------------------------------------------------
  // ANALYTICS
  // ---------------------------------------------------------
  Future<int> getTotalStudents(String supervisorId) async {
    final rows = await getAssignedStudents(supervisorId);
    return rows.length;
  }

  Future<int> getSupervisedCount(String supervisorId) async {
    final semesterId = await _getActiveAttachmentSemesterId();
    if (semesterId == null) return 0;

    final rows = await supabase
        .from('student_attachments')
        .select('student_id')
        .eq('supervisor_id', supervisorId)
        .eq('attachment_semester_id', semesterId)
        .eq('supervised', true);

    return rows.length;
  }

  Future<int> getPendingCount(String supervisorId) async {
    final semesterId = await _getActiveAttachmentSemesterId();
    if (semesterId == null) return 0;

    final rows = await supabase
        .from('student_attachments')
        .select('student_id')
        .eq('supervisor_id', supervisorId)
        .eq('attachment_semester_id', semesterId)
        .eq('supervised', false);

    return rows.length;
  }
  // ---------------------------------------------------------
  // UPCOMING DEADLINES (1–10 DAYS)
  // ---------------------------------------------------------
  Future<int> getUpcomingDeadlines(String supervisorId) async {
    try {
      final semesterId = await _getActiveAttachmentSemesterId();
      if (semesterId == null) return 0;

      final today = DateTime.now();

      // Step 1: Get all students assigned to this supervisor
      final assigned = await supabase
          .from('student_attachments')
          .select('student_id')
          .eq('supervisor_id', supervisorId)
          .eq('attachment_semester_id', semesterId);

      final studentIds = assigned.map((row) => row['student_id']).toList();
      if (studentIds.isEmpty) return 0;

      // Step 2: Get end_date from industrial_attachment_details
      final details = await supabase
          .from('industrial_attachment_details')
          .select('student_id, end_date')
          .inFilter('student_id', studentIds);

      int count = 0;

      for (var row in details) {
        final raw = row['end_date'];
        if (raw == null) continue;

        DateTime? deadline;
        try {
          deadline = DateTime.parse(raw.toString());
        } catch (_) {
          continue; // skip invalid dates
        }

        final daysLeft = deadline.difference(today).inDays;

        if (daysLeft >= 1 && daysLeft <= 10) {
          count++;
        }
      }

      return count;
    } catch (e) {
      print("DEADLINES ERROR: $e");
      throw Exception("Failed to fetch upcoming deadlines: $e");
    }
  }
}
