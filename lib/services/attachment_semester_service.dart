import 'package:supabase_flutter/supabase_flutter.dart';

class AttachmentSemesterService {
  final supabase = Supabase.instance.client;

  // ---------------------------------------------------------
  // GET ALL SEMESTERS (WITH REGISTERED UNITS)
  // ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> getSemesters() async {
    final data = await supabase
        .from('attachment_semesters')
        .select('''
          *,
          registration_windows (
            id,
            year_of_study,
            semester_number,
            school:schools(name),
            department:departments(name),
            program:programs(name)
          )
        ''')
        .order('start_year', ascending: false)
        .order('start_month', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  // ---------------------------------------------------------
  // CREATE SEMESTER
  // ---------------------------------------------------------
  Future<void> createSemester({
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await supabase.from('attachment_semesters').insert({
      'name': name,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'start_month': startDate.month,
      'start_year': startDate.year,
      'end_month': endDate.month,
      'end_year': endDate.year,
      'is_active': false,
    });
  }

  // ---------------------------------------------------------
  // UPDATE SEMESTER
  // ---------------------------------------------------------
  Future<void> updateSemester({
    required String id,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await supabase.from('attachment_semesters').update({
      'name': name,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'start_month': startDate.month,
      'start_year': startDate.year,
      'end_month': endDate.month,
      'end_year': endDate.year,
    }).eq('id', id);
  }

  // ---------------------------------------------------------
  // ACTIVATE SEMESTER (ONLY ONE ACTIVE)
  // ---------------------------------------------------------
  Future<void> activateSemester(String id) async {
    // Deactivate all
    await supabase
        .from('attachment_semesters')
        .update({'is_active': false})
        .neq('id', id);

    // Activate selected
    await supabase
        .from('attachment_semesters')
        .update({'is_active': true})
        .eq('id', id);
  }

  // ---------------------------------------------------------
  // DELETE SEMESTER
  // ---------------------------------------------------------
  Future<void> deleteSemester(String id) async {
    await supabase.from('attachment_semesters').delete().eq('id', id);
  }

  Future<Map<String, dynamic>?> getActiveSemester() async {
    final data = await supabase
        .from('attachment_semesters')
        .select()
        .eq('is_active', true)
        .maybeSingle();

    return data;
  }
}
