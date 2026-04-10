import '../services/academic_service.dart';
import '../models/school.dart';
import '../models/department.dart';
import '../models/program.dart';

class AcademicDropdownHelper {
  final AcademicService _service = AcademicService();

  // ---------------------------
  // Load all schools
  // ---------------------------
  Future<List<School>> loadSchools() async {
    try {
      final schools = await _service.getSchools();
      return schools;
    } catch (e) {
      throw Exception("Failed to load schools: $e");
    }
  }

  // ---------------------------
  // Load departments for a school
  // ---------------------------
  Future<List<Department>> loadDepartments(String schoolId) async {
    try {
      final departments = await _service.getDepartments(schoolId);
      return departments;
    } catch (e) {
      throw Exception("Failed to load departments: $e");
    }
  }

  // ---------------------------
  // Load programs for a department
  // ---------------------------
  Future<List<ProgramModel>> loadPrograms(String departmentId) async {
    try {
      final programs = await _service.getPrograms(departmentId);
      return programs;
    } catch (e) {
      throw Exception("Failed to load programs: $e");
    }
  }
}
