import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:e_attachment/constants.dart';

class AdminService {
  // Singleton setup
  AdminService._privateConstructor();
  static final AdminService _instance = AdminService._privateConstructor();
  factory AdminService() => _instance;

  final supabase = Supabase.instance.client;

  // ===========================================================================
  // ATTACHMENT SEMESTERS
  // ===========================================================================

  Future<List<Map<String, dynamic>>> getAttachmentSemesters() async {
    try {
      final data = await supabase
          .from('attachment_semesters')
          .select()
          .order('start_date', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> createAttachmentSemester({
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      await supabase.from('attachment_semesters').insert({
        'name': name,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'is_active': false,
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> setActiveAttachmentSemester(String id) async {
    try {
      await supabase
          .from('attachment_semesters')
          .update({'is_active': false})
          .neq('id', id);

      await supabase
          .from('attachment_semesters')
          .update({'is_active': true})
          .eq('id', id);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deactivateAttachmentSemester(String id) async {
    try {
      await supabase
          .from('attachment_semesters')
          .update({'is_active': false})
          .eq('id', id);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getActiveAttachmentSemester() async {
    try {
      return await supabase
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // REGISTRATION WINDOWS
  // ===========================================================================

  Future<void> createRegistrationWindow({
    required String attachmentSemesterId,
    String? schoolId,
    String? departmentId,
    String? programId,
    required int yearOfStudy,
    required int semesterNumber,
    required bool registrationOpen,
  }) async {
    try {
      final payload = <String, dynamic>{
        'attachment_semester_id': attachmentSemesterId,
        'year_of_study': yearOfStudy,
        'semester_number': semesterNumber,
        'registration_open': registrationOpen,
      };

      if (schoolId != null) payload['school_id'] = schoolId;
      if (departmentId != null) payload['department_id'] = departmentId;
      if (programId != null) payload['program_id'] = programId;

      await supabase.from('registration_windows').insert(payload);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getRegistrationWindows() async {
    try {
      final data = await supabase
          .from('registration_windows')
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // PAYMENT SUBMISSIONS
  // ===========================================================================

  Future<List<Map<String, dynamic>>> getRegisteredStudents() async {
    try {
      final active = await getActiveAttachmentSemester();
      if (active == null) return [];

      final semesterId = active['id'];

      final data = await supabase
          .from('receipt_submissions')
          .select('''
                id,
                student_id,
                payment_receipt_url,
                payment_verified,
                payment_status,
                created_at,
                profiles:profiles!receipt_submissions_student_id_fkey (
                  id,
                  full_name,
                  reg_number,
                  email,
                  year_of_study,
                  current_semester,
                  school:schools!profiles_school_id_fkey(name),
                  department:departments!profiles_department_id_fkey(name),
                  program:programs!profiles_program_id_fkey(name)
                )
              ''')
          .eq('attachment_semester_id', semesterId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> verifyPayment(String studentId, bool approve) async {
    try {
      final active = await getActiveAttachmentSemester();
      if (active == null) return;

      final semesterId = active['id'];

      await supabase
          .from('receipt_submissions')
          .update({
            'payment_verified': approve,
            'payment_status': approve ? 'approved' : 'rejected',
          })
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId);
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // STUDENTS WITH ATTACHMENTS
  // ===========================================================================

  Future<List<Map<String, dynamic>>> getStudentsWithAttachments() async {
    try {
      final active = await getActiveAttachmentSemester();
      if (active == null) return [];

      final semesterId = active['id'];

      final result = await supabase
          .from('student_attachments')
          .select('''
        *,
        profiles:profiles!student_attachments_student_id_fkey (
          id,
          full_name,
          reg_number,
          school_id,
          department_id,
          program_id,
          year_of_study,
          current_semester
        )
      ''')
        .eq('attachment_semester_id', semesterId)
        .order('id', ascending: false);

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // SUPERVISORS
  // ===========================================================================

  Future<List<Map<String, dynamic>>> getSupervisors() async {
    try {
      final data = await supabase
          .from('profiles')
          .select('''
            id,
            full_name,
            email,
            school_id,
            department_id,
            program_id,
            auth_id,
            disabled,
            school:schools(name),
            department:departments(name),
            program:programs(name),
            invitations:supervisor_invitations (
              token,
              used,
              expires_at,
              created_at
            )
          ''')
          .eq('role', 'supervisor')
          .order('full_name', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> inviteSupervisor({
    required String fullName,
    required String email,
    required String schoolId,
    required String departmentId,
    String? programId,
  }) async {
    try {
      final response = await supabase.functions.invoke(
        'invite_supervisor',
        body: {
          'full_name': fullName,
          'email': email,
          'school_id': schoolId,
          'department_id': departmentId,
          'program_id': programId,
        },
        headers: {
          'Authorization': 'Bearer $supabaseAnonKey'
        },
      );

      if (response.status != 200) {
        throw Exception(response.data.toString());
      }
    } catch (e) {
      throw Exception("Invitation failed: $e");
    }
  }

  Future<void> resendSupervisorInvite(String supervisorId) async {
    try {
      await _refreshSessionIfRequired();

      final response = await supabase.functions.invoke(
        'invite_supervisor',
        body: {'supervisor_id': supervisorId},
      );

      if (response.status != 200) {
        final errorMsg = response.data is Map ? response.data['error'] : response.data.toString();
        throw Exception(errorMsg ?? "Resend failed");
      }
    } on FunctionException catch (e) {
      if (e.status == 401) {
        throw Exception("Unauthorized: Please log in again.");
      }
      throw Exception("Server Error: ${e.details['message'] ?? e.details}");
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshSessionIfRequired() async {
    final session = supabase.auth.currentSession;
    if (session == null || session.isExpired) {
      await supabase.auth.refreshSession();
    }
  }

  Future<void> disableSupervisor(String supervisorId) async {
    try {
      await supabase
          .from('profiles')
          .update({'disabled': true})
          .eq('id', supervisorId);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> enableSupervisor(String supervisorId) async {
    try {
      await supabase
          .from('profiles')
          .update({'disabled': false})
          .eq('id', supervisorId);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> assignSupervisorToStudent(String studentId, String supervisorId) async {
    try {
      final active = await getActiveAttachmentSemester();
      if (active == null) return;

      final semesterId = active['id'];

      await supabase
          .from('student_attachments')
          .update({'supervisor_id': supervisorId})
          .eq('student_id', studentId)
          .eq('attachment_semester_id', semesterId);
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // DEPARTMENT MINIMUMS
  // ===========================================================================

  Future<void> setDepartmentMinimum({
    required String departmentId,
    required int minimumRequired,
  }) async {
    try {
      await supabase.from('attachment_minimums').upsert({
        'department_id': departmentId,
        'minimum_required': minimumRequired,
      }, onConflict: 'department_id');
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getDepartmentMinimums() async {
    try {
      final data = await supabase
          .from('attachment_minimums')
          .select('''
            id,
            minimum_required,
            department:departments!attachment_minimums_department_id_fkey (
              id,
              name
            )
          ''')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getDepartmentValidityForSemester(String semesterId) async {
    try {
      final data = await supabase.rpc(
        'check_department_attachment_validity',
        params: {'semester_id': semesterId},
      );

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      rethrow;
    }
  }

  // ===========================================================================
  // SEMESTER STATS
  // ===========================================================================

  Future<Map<String, int>> getSemesterStats(String semesterId) async {
    try {
      final eligible = await supabase
          .from('student_attachments')
          .select('id')
          .eq('attachment_semester_id', semesterId);

      final registered = await supabase
          .from('receipt_submissions')
          .select('id')
          .eq('attachment_semester_id', semesterId);

      final paid = await supabase
          .from('receipt_submissions')
          .select('id')
          .eq('attachment_semester_id', semesterId)
          .eq('payment_verified', true);

      final supervised = await supabase
          .from('student_attachments')
          .select('id')
          .eq('attachment_semester_id', semesterId)
          .eq('supervised', true);

      final rewarded = await supabase
          .from('student_attachments')
          .select('id')
          .eq('attachment_semester_id', semesterId)
          .eq('marks_awarded', true);

      return {
        'eligible': eligible.length,
        'registered': registered.length,
        'paid': paid.length,
        'supervised': supervised.length,
        'rewarded': rewarded.length,
      };
    } catch (e) {
      rethrow;
    }
  }

  Future<int?> getDepartmentMinimum(String departmentId) async {
    try {
      final data = await supabase
          .from('attachment_minimums')
          .select('minimum_required')
          .eq('department_id', departmentId)
          .maybeSingle();

      return data?['minimum_required'];
    } catch (e) {
      rethrow;
    }
  }
}
