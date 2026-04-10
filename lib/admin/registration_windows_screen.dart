import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/admin_service.dart';

class RegistrationWindowsScreen extends StatefulWidget {
  const RegistrationWindowsScreen({super.key});

  @override
  State<RegistrationWindowsScreen> createState() =>
      _RegistrationWindowsScreenState();
}

class _RegistrationWindowsScreenState extends State<RegistrationWindowsScreen> {
  final service = AdminService();
  final client = Supabase.instance.client;

  bool loading = true;

  Map<String, dynamic>? activeAttachmentSemester;
  List<Map<String, dynamic>> windows = [];

  // Academic data
  List<Map<String, dynamic>> schools = [];
  List<Map<String, dynamic>> departments = [];
  List<Map<String, dynamic>> programs = [];

  // Selected values
  String? selectedSchoolId;
  String? selectedDepartmentId;
  String? selectedProgramId;
  int? selectedYearOfStudy;
  int? selectedSemesterNumber;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);

    try {
      // Load active attachment semester
      final active = await client
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      // Load academic structure
      final sch = await client.from('schools').select();
      final deps = await client.from('departments').select();
      final progs = await client.from('programs').select();

      // Load windows for active semester
      List<Map<String, dynamic>> win = [];
      if (active != null) {
        win = await service.getRegistrationWindows();
        win = win
            .where((w) => w['attachment_semester_id'] == active['id'])
            .toList();
      }

      if (mounted) {
        setState(() {
          activeAttachmentSemester = active;
          windows = win;
          schools = List<Map<String, dynamic>>.from(sch);
          departments = List<Map<String, dynamic>>.from(deps);
          programs = List<Map<String, dynamic>>.from(progs);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _createWindow() async {
    if (activeAttachmentSemester == null) return;

    if (selectedYearOfStudy == null || selectedSemesterNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select year and semester.")),
      );
      return;
    }

    try {
      await service.createRegistrationWindow(
        attachmentSemesterId: activeAttachmentSemester!['id'],
        schoolId: selectedSchoolId,
        departmentId: selectedDepartmentId,
        programId: selectedProgramId,
        yearOfStudy: selectedYearOfStudy!,
        semesterNumber: selectedSemesterNumber!,
        registrationOpen: true,
      );
      if (mounted) Navigator.pop(context);
      _resetSelections();
      _loadData();
    } catch (e) {
      print("🔥 ERROR: $e");
    }
  }

  Future<void> _deleteWindow(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Window"),
        content: const Text("Are you sure you want to remove this registration window?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await client.from('registration_windows').delete().eq('id', id);
      _loadData();
    }
  }

  void _resetSelections() {
    selectedSchoolId = null;
    selectedDepartmentId = null;
    selectedProgramId = null;
    selectedYearOfStudy = null;
    selectedSemesterNumber = null;
  }

  String? _schoolName(String? id) {
    if (id == null) return null;
    final match = schools.firstWhere((s) => s['id'] == id, orElse: () => {});
    return match['name'] as String?;
  }

  String? _departmentName(String? id) {
    if (id == null) return null;
    final match = departments.firstWhere((d) => d['id'] == id, orElse: () => {});
    return match['name'] as String?;
  }

  String? _programName(String? id) {
    if (id == null) return null;
    final match = programs.firstWhere((p) => p['id'] == id, orElse: () => {});
    return match['name'] as String?;
  }

  void _openCreateDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) {
          final filteredDepartments = selectedSchoolId == null
              ? <Map<String, dynamic>>[]
              : departments.where((d) => d['school_id'] == selectedSchoolId).toList();

          final filteredPrograms = selectedDepartmentId == null
              ? <Map<String, dynamic>>[]
              : programs.where((p) => p['department_id'] == selectedDepartmentId).toList();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text("Add Registration Window", style: TextStyle(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Define which students are allowed to register for this semester.", 
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "School (Optional)",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.school_outlined),
                    ),
                    value: selectedSchoolId,
                    items: schools.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text(s['name'], overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) {
                      setStateDialog(() {
                        selectedSchoolId = v;
                        selectedDepartmentId = null;
                        selectedProgramId = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "Department (Optional)",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.account_tree_outlined),
                    ),
                    value: selectedDepartmentId,
                    items: filteredDepartments.map((d) => DropdownMenuItem(value: d['id'] as String, child: Text(d['name'], overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) {
                      setStateDialog(() {
                        selectedDepartmentId = v;
                        selectedProgramId = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "Program (Optional)",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.menu_book_outlined),
                    ),
                    value: selectedProgramId,
                    items: filteredPrograms.map((p) => DropdownMenuItem(value: p['id'] as String, child: Text(p['name'], overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setStateDialog(() => selectedProgramId = v),
                  ),
                  const Divider(height: 32),
                  
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          decoration: InputDecoration(
                            labelText: "Year",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          value: selectedYearOfStudy,
                          items: List.generate(5, (i) => DropdownMenuItem(value: i + 1, child: Text("Year ${i + 1}"))),
                          onChanged: (v) => setStateDialog(() => selectedYearOfStudy = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          decoration: InputDecoration(
                            labelText: "Semester",
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          value: selectedSemesterNumber,
                          items: const [
                            DropdownMenuItem(value: 1, child: Text("Sem 1")),
                            DropdownMenuItem(value: 2, child: Text("Sem 2")),
                          ],
                          onChanged: (v) => setStateDialog(() => selectedSemesterNumber = v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                onPressed: _createWindow,
                child: const Text("Create Window"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Registration Windows", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: activeAttachmentSemester == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _openCreateDialog,
              backgroundColor: Colors.blue.shade800,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Add Window", style: TextStyle(color: Colors.white)),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (activeAttachmentSemester == null)
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.event_busy, size: 80, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          const Text("No active semester found", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                          const Text("Please activate a semester in Attachment Semesters first.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  else ...[
                    // HEADER CARD
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue.shade800, Colors.blue.shade600],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Active Attachment Cycle", style: TextStyle(color: Colors.white70, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(activeAttachmentSemester!['name'], 
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          const Text("Only students matching the windows below will be able to register for this cycle.", 
                            style: TextStyle(color: Colors.white60, fontSize: 12)),
                        ],
                      ),
                    ),
                    
                    const Padding(
                      padding: EdgeInsets.only(top: 24, bottom: 12),
                      child: Text("Configured Windows", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),

                    if (windows.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            children: [
                              Icon(Icons.door_front_door_outlined, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              const Text("No registration windows defined yet", style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                      )
                    else
                      ...windows.map((w) {
                        final scope = "Year ${w['year_of_study']} • Sem ${w['semester_number']}";
                        final sch = _schoolName(w['school_id']);
                        final dep = _departmentName(w['department_id']);
                        final prog = _programName(w['program_id']);

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
                                  child: Icon(Icons.lock_open, color: Colors.amber.shade800),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(scope, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      const SizedBox(height: 4),
                                      Text(
                                        prog ?? dep ?? sch ?? "All Schools & Programs",
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                      ),
                                      if (prog != null && dep != null) ...[
                                        const SizedBox(height: 2),
                                        Text("Dept: $dep", style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => _deleteWindow(w['id']),
                                  tooltip: "Remove Window",
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),
    );
  }
}
