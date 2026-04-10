import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/school.dart';
import '../models/department.dart';
import '../models/program.dart';

class AcademicService {
  final supabase = Supabase.instance.client;

  // ---------------------------
  // SCHOOLS (LIST)
  // ---------------------------
  Future<List<School>> getSchools() async {
    final data = await supabase.from('schools').select().order('name');
    return data.map<School>((m) => School.fromMap(m)).toList();
  }

  Future<void> createSchool(String name) async {
    await supabase.from('schools').insert({'name': name});
  }

  // ---------------------------
  // DEPARTMENTS (LIST)
  // ---------------------------
  Future<List<Department>> getDepartments(String schoolId) async {
    final data = await supabase
        .from('departments')
        .select()
        .eq('school_id', schoolId)
        .order('name');

    return data.map<Department>((m) => Department.fromMap(m)).toList();
  }

  Future<void> createDepartment({
    required String schoolId,
    required String name,
  }) async {
    await supabase.from('departments').insert({
      'school_id': schoolId,
      'name': name,
    });
  }

  // ---------------------------
  // PROGRAMS (LIST)
  // ---------------------------
  Future<List<ProgramModel>> getPrograms(String departmentId) async {
    final data = await supabase
        .from('programs')
        .select()
        .eq('department_id', departmentId)
        .order('name');

    return data.map<ProgramModel>((m) => ProgramModel.fromMap(m)).toList();
  }

  Future<void> createProgram({
    required String departmentId,
    required String name,
    required String level,
  }) async {
    await supabase.from('programs').insert({
      'department_id': departmentId,
      'name': name,
      'level': level,
    });
  }

  // ---------------------------
  // UPDATE + DELETE SCHOOLS
  // ---------------------------
  Future<void> updateSchool(String id, String name) async {
    await supabase.from('schools').update({'name': name}).eq('id', id);
  }

  Future<void> deleteSchool(String id) async {
    await supabase.from('schools').delete().eq('id', id);
  }

  // ---------------------------
  // UPDATE + DELETE DEPARTMENTS
  // ---------------------------
  Future<void> updateDepartment(String id, String name) async {
    await supabase.from('departments').update({'name': name}).eq('id', id);
  }

  Future<void> deleteDepartment(String id) async {
    await supabase.from('departments').delete().eq('id', id);
  }

  // ---------------------------
  // UPDATE + DELETE PROGRAMS
  // ---------------------------
  Future<void> updateProgram({
    required String id,
    required String name,
    required String level,
  }) async {
    await supabase.from('programs').update({
      'name': name,
      'level': level,
    }).eq('id', id);
  }

  Future<void> deleteProgram(String id) async {
    await supabase.from('programs').delete().eq('id', id);
  }

  // ---------------------------
  // GET SINGLE SCHOOL BY ID (MAP-BASED)
  // ---------------------------
  Future<Map<String, dynamic>?> getSchoolById(String id) async {
    final data = await supabase
        .from('schools')
        .select()
        .eq('id', id)
        .maybeSingle();

    return data;
  }

  // ---------------------------
  // GET SINGLE DEPARTMENT BY ID (MAP-BASED)
  // ---------------------------
  Future<Map<String, dynamic>?> getDepartmentById(String id) async {
    final data = await supabase
        .from('departments')
        .select()
        .eq('id', id)
        .maybeSingle();

    return data;
  }

  // ---------------------------
  // GET SINGLE PROGRAM BY ID (MAP-BASED)
  // ---------------------------
  Future<Map<String, dynamic>?> getProgramById(String id) async {
    final data = await supabase
        .from('programs')
        .select()
        .eq('id', id)
        .maybeSingle();

    return data;
  }
  Future<int?> getDepartmentMinimum(String departmentId) async {
    final data = await supabase
        .from('attachment_minimums')
        .select('minimum_required')
        .eq('department_id', departmentId)
        .maybeSingle();

    return data?['minimum_required'];
  }
  Future<void> setDepartmentMinimum({
    required String departmentId,
    required int minimumRequired,
  }) async {
    await supabase.from('attachment_minimums').upsert({
      'department_id': departmentId,
      'minimum_required': minimumRequired,
    }, onConflict: 'department_id');
  }

}
