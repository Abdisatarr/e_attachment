import 'package:supabase_flutter/supabase_flutter.dart';

class StudentService {
  final supabase = Supabase.instance.client;

  // ===========================================================================
  // ACTIVE ATTACHMENT SEMESTER
  // ===========================================================================
  Future<Map<String, dynamic>?> getActiveAttachmentSemester() async {
    try {
      return await supabase
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();
    } catch (e) {
      throw Exception("Failed to load active attachment semester: $e");
    }
  }

  // ===========================================================================
  // RECEIPT SUBMISSION (KEPT + UPDATED)
  // ===========================================================================
  Future<Map<String, dynamic>?> getReceiptSubmission(String studentId) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) return null;

      return await supabase
          .from('receipt_submissions')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semester['id'])
          .maybeSingle();
    } catch (e) {
      throw Exception("Failed to load receipt submission: $e");
    }
  }

  Future<void> submitReceipt({
    required String studentId,
    required String receiptUrl,
  }) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) throw Exception("No active attachment semester.");

      await supabase.from('receipt_submissions').upsert({
        'student_id': studentId,
        'attachment_semester_id': semester['id'],
        'payment_receipt_url': receiptUrl,
        'payment_status': 'pending',
        'payment_verified': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception("Failed to submit receipt: $e");
    }
  }

  // ===========================================================================
  // INDUSTRIAL ATTACHMENT DETAILS
  // ===========================================================================
  Future<Map<String, dynamic>?> getIndustrialDetails(String studentId) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) return null;

      return await supabase
          .from('industrial_attachment_details')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semester['id'])
          .maybeSingle();
    } catch (e) {
      throw Exception("Failed to load industrial details: $e");
    }
  }

  // ===========================================================================
  // ACADEMIC ATTACHMENT (student_attachments)
  // ===========================================================================
  Future<Map<String, dynamic>?> getAcademicAttachment(String studentId) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) return null;

      return await supabase
          .from('student_attachments')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semester['id'])
          .maybeSingle();
    } catch (e) {
      throw Exception("Failed to load academic attachment: $e");
    }
  }

  Future<void> createAcademicAttachment(String studentId) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) throw Exception("No active attachment semester.");

      await supabase.from('student_attachments').insert({
        'student_id': studentId,
        'attachment_semester_id': semester['id'],
      });
    } catch (e) {
      throw Exception("Failed to create academic attachment: $e");
    }
  }

  // ===========================================================================
  // SUPERVISOR PROFILE (MISSING METHOD FIXED)
  // ===========================================================================
  Future<Map<String, dynamic>?> getSupervisorProfile(String supervisorId) async {
    try {
      return await supabase
          .from('profiles')
          .select('id, full_name, email, phone_number')
          .eq('id', supervisorId)
          .maybeSingle();
    } catch (e) {
      throw Exception("Failed to load supervisor profile: $e");
    }
  }

  // ===========================================================================
  // PROFILE UPDATE
  // ===========================================================================
  Future<void> updateProfile(String userId, Map<String, dynamic> updates) async {
    try {
      await supabase.from('profiles').update(updates).eq('id', userId);
    } catch (e) {
      throw Exception("Failed to update profile: $e");
    }
  }

  // ===========================================================================
  // NOTIFICATIONS
  // ===========================================================================
  Future<List<Map<String, dynamic>>> getNotifications(String userId) async {
    try {
      return await supabase
          .from('notifications')
          .select()
          .eq('target_user_id', userId)
          .order('created_at', ascending: false);
    } catch (e) {
      throw Exception("Failed to load notifications: $e");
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

  // ===========================================================================
  // WEEKLY CHECK-INS
  // ===========================================================================
  Future<List<Map<String, dynamic>>> getWeeklyCheckins(String studentId) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) return [];

      return await supabase
          .from('weekly_checkins')
          .select()
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semester['id'])
          .order('week_number', ascending: true);
    } catch (e) {
      throw Exception("Failed to load weekly check-ins: $e");
    }
  }

  Future<void> submitCheckIn(String studentId, int weekNumber) async {
    try {
      final semester = await getActiveAttachmentSemester();
      if (semester == null) throw Exception("No active attachment semester.");

      await supabase.from('weekly_checkins').upsert({
        'student_id': studentId,
        'attachment_semester_id': semester['id'],
        'week_number': weekNumber,
        'submitted_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception("Failed to submit check-in: $e");
    }
  }
}
