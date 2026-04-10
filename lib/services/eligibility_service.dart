import 'package:supabase_flutter/supabase_flutter.dart';

class EligibilityService {
  final client = Supabase.instance.client;

  // ===========================================================================
  // 1. Load student profile + program details
  // ===========================================================================
  Future<Map<String, dynamic>> _loadProfile(String regNumber) async {
    final profile = await client
        .from('profiles')
        .select('''
          id,
          full_name,
          reg_number,
          school_id,
          department_id,
          program_id,
          year_of_study,
          current_semester,
          programs(id, name, level)
        ''')
        .ilike('reg_number', regNumber)
        .maybeSingle();

    if (profile == null) {
      return {"ok": false, "message": "Profile not found."};
    }

    return {"ok": true, "data": profile};
  }

  // ===========================================================================
  // 2. Check eligibility
  // ===========================================================================
  Future<Map<String, dynamic>> checkEligibility(String regNumber) async {
    // Load profile
    final profileResult = await _loadProfile(regNumber);
    if (!profileResult["ok"]) return profileResult;

    final profile = profileResult["data"];
    final program = profile['programs'];
    final year = profile['year_of_study'];
    final sem = profile['current_semester'];

    // Program rules
    bool eligibleYear = false;

    if (program['level'].toString().toLowerCase() == "degree") {
      eligibleYear = (year == 3 || year == 4);
    } else {
      eligibleYear = (year == 1); // Diploma/Certificate
    }

    if (!eligibleYear) {
      return {
        "ok": false,
        "message": "You are not in the required year for attachment."
      };
    }

    if (sem != 1 && sem != 2) {
      return {
        "ok": false,
        "message": "Attachment is only allowed in semester 1 or 2."
      };
    }

    // Active attachment semester
    final activeAttachment = await client
        .from('attachment_semesters')
        .select()
        .eq('is_active', true)
        .maybeSingle();

    if (activeAttachment == null) {
      return {"ok": false, "message": "Attachment semester is not active."};
    }

    final attachmentSemesterId = activeAttachment['id'];

    // Registration window
    final window = await client
        .from('registration_windows')
        .select()
        .eq('attachment_semester_id', attachmentSemesterId)
        .eq('school_id', profile['school_id'])
        .eq('department_id', profile['department_id'])
        .eq('program_id', profile['program_id'])
        .eq('year_of_study', year)
        .eq('semester_number', sem)
        .eq('registration_open', true)
        .maybeSingle();

    if (window == null) {
      return {
        "ok": false,
        "message": "Registration is not open for your academic group."
      };
    }

    // Payment approval
    final payment = await client
        .from('receipt_submissions')
        .select()
        .eq('student_id', profile['id'])
        .eq('attachment_semester_id', attachmentSemesterId)
        .eq('payment_verified', true)
        .maybeSingle();

    if (payment == null) {
      return {
        "ok": false,
        "message": "Your attachment payment has not been approved."
      };
    }

    // Already registered?
    final existing = await client
        .from('student_attachments')
        .select()
        .eq('student_id', profile['id'])
        .eq('attachment_semester_id', attachmentSemesterId)
        .maybeSingle();

    if (existing != null) {
      return {
        "ok": false,
        "message": "You have already registered for attachment."
      };
    }

    return {"ok": true, "message": "Eligible", "profile": profile};
  }

  // ===========================================================================
  // 3. Register student
  // ===========================================================================
  Future<bool> registerStudent(String regNumber) async {
    final eligibility = await checkEligibility(regNumber);

    if (eligibility["ok"] == false) {
      return false;
    }

    final profile = eligibility["profile"];

    final activeAttachment = await client
        .from('attachment_semesters')
        .select()
        .eq('is_active', true)
        .maybeSingle();

    await client.from('student_attachments').insert({
      'student_id': profile['id'],
      'attachment_semester_id': activeAttachment!['id'],
    });

    return true;
  }
}
