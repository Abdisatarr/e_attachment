import 'package:flutter/material.dart';
import '../../services/academic_service.dart';
import '../../models/school.dart';
import '../../models/department.dart';
import '../../models/program.dart';

class ManageProgramsScreen extends StatefulWidget {
  const ManageProgramsScreen({super.key});

  @override
  State<ManageProgramsScreen> createState() => _ManageProgramsScreenState();
}

class _ManageProgramsScreenState extends State<ManageProgramsScreen> {
  final _academicService = AcademicService();

  bool _loadingSchools = true;
  bool _loadingDepartments = false;
  bool _loadingPrograms = false;

  List<School> _schools = [];
  List<Department> _departments = [];
  List<ProgramModel> _programs = [];

  School? _selectedSchool;
  Department? _selectedDepartment;

  @override
  void initState() {
    super.initState();
    _loadSchools();
  }

  // ---------------------------------------------------------
  // LOAD SCHOOLS
  // ---------------------------------------------------------
  Future<void> _loadSchools() async {
    setState(() => _loadingSchools = true);
    try {
      final data = await _academicService.getSchools();
      if (mounted) {
        setState(() {
          _schools = data;
          _loadingSchools = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingSchools = false);
    }
  }

  // ---------------------------------------------------------
  // LOAD DEPARTMENTS
  // ---------------------------------------------------------
  Future<void> _loadDepartments() async {
    if (_selectedSchool == null) return;

    setState(() => _loadingDepartments = true);
    try {
      final data = await _academicService.getDepartments(_selectedSchool!.id);
      if (mounted) {
        setState(() {
          _departments = data;
          _selectedDepartment = null;
          _programs = [];
          _loadingDepartments = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingDepartments = false);
    }
  }

  // ---------------------------------------------------------
  // LOAD PROGRAMS
  // ---------------------------------------------------------
  Future<void> _loadPrograms() async {
    if (_selectedDepartment == null) return;

    setState(() => _loadingPrograms = true);
    try {
      final data = await _academicService.getPrograms(_selectedDepartment!.id);
      if (mounted) {
        setState(() {
          _programs = data;
          _loadingPrograms = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingPrograms = false);
    }
  }

  // ---------------------------------------------------------
  // ADD / EDIT PROGRAM DIALOG
  // ---------------------------------------------------------
  void _showProgramDialog({ProgramModel? program}) {
    final nameController = TextEditingController(text: program?.name ?? "");
    String level = program?.level ?? "Degree";

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(program == null ? "Add Program" : "Edit Program",
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: "Program Name",
                      hintText: "e.g., B.Sc. Computer Science",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.label_important_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: "Academic Level",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.layers_outlined),
                    ),
                    value: level,
                    items: const [
                      DropdownMenuItem(value: "Degree", child: Text("Degree")),
                      DropdownMenuItem(value: "Diploma", child: Text("Diploma")),
                      DropdownMenuItem(value: "Certificate", child: Text("Certificate")),
                    ],
                    onChanged: (v) => setDialogState(() => level = v!),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty || _selectedDepartment == null) return;

              if (program == null) {
                await _academicService.createProgram(
                  departmentId: _selectedDepartment!.id,
                  name: name,
                  level: level,
                );
              } else {
                await _academicService.updateProgram(
                  id: program.id,
                  name: name,
                  level: level,
                );
              }

              if (mounted) {
                Navigator.pop(context);
                _loadPrograms();
              }
            },
            child: Text(program == null ? "Add" : "Save Changes"),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // DELETE CONFIRMATION
  // ---------------------------------------------------------
  void _confirmDelete(ProgramModel program) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Program", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("Are you sure you want to delete '${program.name}'? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              await _academicService.deleteProgram(program.id);
              if (mounted) {
                Navigator.pop(context);
                _loadPrograms();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Manage Programs", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: _selectedDepartment == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showProgramDialog(),
              backgroundColor: Colors.blue.shade800,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Add Program", style: TextStyle(color: Colors.white)),
            ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Filters", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            
            // SCHOOL DROPDOWN
            _loadingSchools
                ? const LinearProgressIndicator()
                : DropdownButtonFormField<School>(
                    decoration: InputDecoration(
                      labelText: "Select School",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    value: _selectedSchool,
                    items: _schools
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.name, style: const TextStyle(fontSize: 14)),
                            ))
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSchool = value;
                        _departments = [];
                        _programs = [];
                        _selectedDepartment = null;
                      });
                      _loadDepartments();
                    },
                  ),

            const SizedBox(height: 12),

            // DEPARTMENT DROPDOWN
            if (_selectedSchool != null)
              _loadingDepartments
                  ? const LinearProgressIndicator()
                  : DropdownButtonFormField<Department>(
                      decoration: InputDecoration(
                        labelText: "Select Department",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      value: _selectedDepartment,
                      items: _departments
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d.name, style: const TextStyle(fontSize: 14)),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDepartment = value;
                          _programs = [];
                        });
                        _loadPrograms();
                      },
                    ),

            const SizedBox(height: 24),

            // PROGRAM LIST
            Expanded(
              child: _selectedDepartment == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.layers_outlined, size: 80, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text("Selection Required", 
                            style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 40),
                            child: Text("Select a school and department to view or manage academic programs", 
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                          ),
                        ],
                      ),
                    )
                  : _loadingPrograms
                      ? const Center(child: CircularProgressIndicator())
                      : _programs.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.menu_book_outlined, size: 80, color: Colors.grey.shade300),
                                  const SizedBox(height: 16),
                                  Text("No Programs Found", 
                                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                                  Text("No programs registered in ${_selectedDepartment!.name}", 
                                    style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Programs in ${_selectedDepartment!.name}",
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blueGrey),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _programs.length,
                                    itemBuilder: (_, index) {
                                      final program = _programs[index];
                                      return Card(
                                        elevation: 0,
                                        margin: const EdgeInsets.only(bottom: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                          side: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        child: ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor: Colors.blue.shade50,
                                            child: Icon(Icons.school_outlined, color: Colors.blue.shade800),
                                          ),
                                          title: Text(
                                            program.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          subtitle: Text("${program.level} Program"),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                tooltip: "Edit",
                                                icon: const Icon(Icons.edit_outlined, color: Colors.orange),
                                                onPressed: () => _showProgramDialog(program: program),
                                              ),
                                              IconButton(
                                                tooltip: "Delete",
                                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                                onPressed: () => _confirmDelete(program),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
