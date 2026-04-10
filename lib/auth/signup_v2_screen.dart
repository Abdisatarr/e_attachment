import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/email_generator.dart';
import '../helpers/academic_dropdown_helper.dart';
import '../services/auth_service.dart';

import '../models/school.dart';
import '../models/department.dart';
import '../models/program.dart';
import 'package:e_attachment/auth/login_screen.dart';

class SignUpV2Screen extends StatefulWidget {
  const SignUpV2Screen({super.key});

  @override
  State<SignUpV2Screen> createState() => _SignUpV2ScreenState();
}

class _SignUpV2ScreenState extends State<SignUpV2Screen> {
  final _formKey = GlobalKey<FormState>();
  final _helper = AcademicDropdownHelper();

  // Controllers
  final fullNameCtrl = TextEditingController();
  final regCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final confirmPasswordCtrl = TextEditingController();

  // Focus Nodes
  final _nameFocus = FocusNode();
  final _regFocus = FocusNode();
  final _passFocus = FocusNode();
  final _confirmPassFocus = FocusNode();

  // UI state
  bool loading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  String? errorMessage;

  String generatedEmail = "";

  // Dropdown data
  List<School> schools = [];
  List<Department> departments = [];
  List<ProgramModel> programs = [];

  School? selectedSchool;
  Department? selectedDepartment;
  ProgramModel? selectedProgram;

  int? yearOfStudy;
  int? currentSemester;

  List<int> yearOptions = [];
  List<int> semesterOptions = [1, 2];

  @override
  void initState() {
    super.initState();
    loadSchools();
  }

  @override
  void dispose() {
    fullNameCtrl.dispose();
    regCtrl.dispose();
    passwordCtrl.dispose();
    confirmPasswordCtrl.dispose();
    _nameFocus.dispose();
    _regFocus.dispose();
    _passFocus.dispose();
    _confirmPassFocus.dispose();
    super.dispose();
  }

  Future<void> loadSchools() async {
    try {
      final data = await _helper.loadSchools();
      if (mounted) setState(() => schools = data);
    } catch (e) {
      if (mounted) setState(() => errorMessage = "Failed to load academic structure.");
    }
  }

  Future<void> loadDepartments(String schoolId) async {
    try {
      final data = await _helper.loadDepartments(schoolId);
      if (mounted) setState(() => departments = data);
    } catch (e) {
      if (mounted) setState(() => errorMessage = "Failed to load departments.");
    }
  }

  Future<void> loadPrograms(String departmentId) async {
    try {
      final data = await _helper.loadPrograms(departmentId);
      if (mounted) setState(() => programs = data);
    } catch (e) {
      if (mounted) setState(() => errorMessage = "Failed to load programs.");
    }
  }

  void updateYearSemesterOptions() {
    if (selectedProgram == null) return;

    final level = selectedProgram!.level;

    if (level == "Degree") {
      yearOptions = [1, 2, 3, 4];
    } else if (level == "Diploma" || level == "Certificate") {
      yearOptions = [1, 2, 3];
    } else {
      yearOptions = [1, 2];
    }

    setState(() {
      yearOfStudy = null;
      currentSemester = null;
    });
  }

  Future<bool> regExists(String reg) async {
    try {
      final res = await Supabase.instance.client
          .from('profiles')
          .select('reg_number')
          .eq('reg_number', reg)
          .maybeSingle();
      return res != null;
    } catch (e) {
      return false;
    }
  }

  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedSchool == null ||
        selectedDepartment == null ||
        selectedProgram == null ||
        yearOfStudy == null ||
        currentSemester == null) {
      setState(() => errorMessage = "Please complete all academic fields");
      return;
    }

    final reg = regCtrl.text.trim().toUpperCase();
    final email = EmailGenerator.fromRegNumber(reg);

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      if (await regExists(reg)) {
        if (mounted) {
          setState(() {
            errorMessage = "This registration number is already registered";
            loading = false;
          });
        }
        return;
      }

      await AuthService().signUp(
        email: email,
        password: passwordCtrl.text.trim(),
        fullName: fullNameCtrl.text.trim(),
        role: "student",
        regNumber: reg,
        schoolId: selectedSchool!.id,
        departmentId: selectedDepartment!.id,
        programId: selectedProgram!.id,
        yearOfStudy: yearOfStudy!,
        currentSemester: currentSemester!,
        phoneNumber: "",
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Account created successfully! Please login."),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = "Failed to create account. Email might already exist or server error.";
          loading = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blue, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Student Registration", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                children: [
                  // Header Section
                  const Icon(Icons.school_outlined, size: 64, color: Colors.blue),
                  const SizedBox(height: 16),
                  const Text(
                    "Create Account",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xff1e293b)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Join the e-Attachment portal as a student",
                    style: TextStyle(fontSize: 14, color: Color(0xff64748b)),
                  ),
                  const SizedBox(height: 32),

                  if (errorMessage != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade100),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: TextStyle(color: Colors.red.shade700, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Personal Information", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: fullNameCtrl,
                          focusNode: _nameFocus,
                          textInputAction: TextInputAction.next,
                          onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_regFocus),
                          decoration: _inputDecoration("Full Name", Icons.person_outline),
                          validator: (v) => v == null || v.isEmpty ? "Full name is required" : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: regCtrl,
                          focusNode: _regFocus,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration("Registration Number", Icons.badge_outlined).copyWith(
                            hintText: "e.g. BSCS/2023/51459",
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Registration number is required";
                            final regExp = RegExp(r'^[a-zA-Z]+\/\d{4}\/\d+$');
                            if (!regExp.hasMatch(v.trim())) {
                              return "Format: CODE/YEAR/NUMBER (e.g. AB/2023/123)";
                            }
                            return null;
                          },
                          onChanged: (v) {
                            setState(() {
                              generatedEmail = EmailGenerator.fromRegNumber(v.trim());
                            });
                          },
                        ),
                        if (generatedEmail.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, left: 4),
                            child: Text(
                              "Institutional Email: $generatedEmail",
                              style: TextStyle(fontSize: 12, color: Colors.blue.shade700, fontWeight: FontWeight.w500),
                            ),
                          ),

                        const SizedBox(height: 32),
                        const Text("Academic Details", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<School>(
                          value: selectedSchool,
                          isExpanded: true,
                          items: schools.map((s) => DropdownMenuItem(value: s, child: Text(s.name, style: const TextStyle(fontSize: 14)))).toList(),
                          onChanged: (s) {
                            setState(() {
                              selectedSchool = s;
                              selectedDepartment = null;
                              selectedProgram = null;
                              departments = [];
                              programs = [];
                            });
                            if (s != null) loadDepartments(s.id);
                          },
                          decoration: _inputDecoration("Select School", Icons.account_balance_outlined),
                          validator: (v) => v == null ? "Please select your school" : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<Department>(
                          value: selectedDepartment,
                          isExpanded: true,
                          items: departments.map((d) => DropdownMenuItem(value: d, child: Text(d.name, style: const TextStyle(fontSize: 14)))).toList(),
                          onChanged: (d) {
                            setState(() {
                              selectedDepartment = d;
                              selectedProgram = null;
                              programs = [];
                            });
                            if (d != null) loadPrograms(d.id);
                          },
                          decoration: _inputDecoration("Select Department", Icons.account_tree_outlined),
                          validator: (v) => v == null ? "Please select your department" : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<ProgramModel>(
                          value: selectedProgram,
                          isExpanded: true,
                          items: programs.map((p) => DropdownMenuItem(value: p, child: Text(p.name, style: const TextStyle(fontSize: 14)))).toList(),
                          onChanged: (p) {
                            setState(() {
                              selectedProgram = p;
                              updateYearSemesterOptions();
                            });
                          },
                          decoration: _inputDecoration("Select Program", Icons.menu_book_outlined),
                          validator: (v) => v == null ? "Please select your program" : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: yearOfStudy,
                                items: yearOptions.map((y) => DropdownMenuItem(value: y, child: Text("Year $y", style: const TextStyle(fontSize: 14)))).toList(),
                                onChanged: (y) => setState(() => yearOfStudy = y),
                                decoration: _inputDecoration("Year", Icons.calendar_today_outlined),
                                validator: (v) => v == null ? "Select year" : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: currentSemester,
                                items: semesterOptions.map((s) => DropdownMenuItem(value: s, child: Text("Sem $s", style: const TextStyle(fontSize: 14)))).toList(),
                                onChanged: (s) => setState(() => currentSemester = s),
                                decoration: _inputDecoration("Semester", Icons.tag_outlined),
                                validator: (v) => v == null ? "Select semester" : null,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),
                        const Text("Security", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: passwordCtrl,
                          focusNode: _passFocus,
                          obscureText: _obscurePass,
                          textInputAction: TextInputAction.next,
                          onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_confirmPassFocus),
                          decoration: _inputDecoration("Password", Icons.lock_outline).copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          validator: (v) => v != null && v.length >= 6 ? null : "Password must be at least 6 characters",
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: confirmPasswordCtrl,
                          focusNode: _confirmPassFocus,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => submit(),
                          decoration: _inputDecoration("Confirm Password", Icons.lock_reset_outlined).copyWith(
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Please confirm your password";
                            if (v != passwordCtrl.text) return "Passwords do not match";
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: loading ? null : submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade800,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: loading
                                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text("Create Account", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: RichText(
                              text: TextSpan(
                                text: "Already have an account? ",
                                style: const TextStyle(color: Color(0xff64748b)),
                                children: [
                                  TextSpan(
                                    text: "Login",
                                    style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
