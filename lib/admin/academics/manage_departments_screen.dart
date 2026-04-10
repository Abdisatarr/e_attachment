import 'package:flutter/material.dart';
import '../../services/academic_service.dart';
import '../../models/school.dart';
import '../../models/department.dart';

class ManageDepartmentsScreen extends StatefulWidget {
  const ManageDepartmentsScreen({super.key});

  @override
  State<ManageDepartmentsScreen> createState() => _ManageDepartmentsScreenState();
}

class _ManageDepartmentsScreenState extends State<ManageDepartmentsScreen> {
  final _academicService = AcademicService();

  bool _loadingSchools = true;
  bool _loadingDepartments = false;

  List<School> _schools = [];
  List<Department> _departments = [];

  School? _selectedSchool;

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
  // LOAD DEPARTMENTS FOR SELECTED SCHOOL
  // ---------------------------------------------------------
  Future<void> _loadDepartments() async {
    if (_selectedSchool == null) return;

    setState(() => _loadingDepartments = true);
    try {
      final data = await _academicService.getDepartments(_selectedSchool!.id);
      if (mounted) {
        setState(() {
          _departments = data;
          _loadingDepartments = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingDepartments = false);
    }
  }

  // ---------------------------------------------------------
  // ADD / EDIT DEPARTMENT DIALOG
  // ---------------------------------------------------------
  void _showDepartmentDialog({Department? department}) {
    final controller = TextEditingController(text: department?.name ?? "");

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          department == null ? "Add Department" : "Edit Department",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: "Department Name",
            hintText: "e.g., Computer Science",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.business_outlined),
          ),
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
              final name = controller.text.trim();
              if (name.isEmpty || _selectedSchool == null) return;

              if (department == null) {
                await _academicService.createDepartment(
                  schoolId: _selectedSchool!.id,
                  name: name,
                );
              } else {
                await _academicService.updateDepartment(department.id, name);
              }

              if (mounted) {
                Navigator.pop(context);
                _loadDepartments();
              }
            },
            child: Text(department == null ? "Add" : "Save Changes"),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // SET MINIMUM REQUIRED STUDENTS
  // ---------------------------------------------------------
  void _showMinimumDialog(Department dept) async {
    final currentMin = await _academicService.getDepartmentMinimum(dept.id);
    final controller = TextEditingController(
      text: currentMin?.toString() ?? "",
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Threshold for ${dept.name}", style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Define the minimum number of students required for this department to be valid in a semester.",
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Minimum required students",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.group_outlined),
              ),
            ),
          ],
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
              final value = int.tryParse(controller.text);
              if (value == null || value <= 0) return;

              await _academicService.setDepartmentMinimum(
                departmentId: dept.id,
                minimumRequired: value,
              );

              if (mounted) {
                Navigator.pop(context);
                setState(() {}); // refresh UI
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // DELETE CONFIRMATION
  // ---------------------------------------------------------
  void _confirmDelete(Department department) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete Department", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("Are you sure you want to delete '${department.name}'?\n\nThis will affect programs linked to this department."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              await _academicService.deleteDepartment(department.id);
              if (mounted) {
                Navigator.pop(context);
                _loadDepartments();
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
        title: const Text("Manage Departments", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: _selectedSchool == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showDepartmentDialog(),
              backgroundColor: Colors.blue.shade800,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("Add Department", style: TextStyle(color: Colors.white)),
            ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Filter by School",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _loadingSchools
                ? const Center(child: LinearProgressIndicator())
                : DropdownButtonFormField<School>(
                    decoration: InputDecoration(
                      hintText: "Choose a school...",
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      });
                      _loadDepartments();
                    },
                  ),

            const SizedBox(height: 24),

            Expanded(
              child: _selectedSchool == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.school_outlined, size: 80, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text("No School Selected", 
                            style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                          const Text("Please select a school to view its departments", 
                            style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : _loadingDepartments
                      ? const Center(child: CircularProgressIndicator())
                      : _departments.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.business_outlined, size: 80, color: Colors.grey.shade300),
                                  const SizedBox(height: 16),
                                  Text("No Departments Found", 
                                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                                  Text("No departments registered for ${_selectedSchool!.name}", 
                                    style: const TextStyle(color: Colors.grey), textAlign: TextAlign.center),
                                ],
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Departments in ${_selectedSchool!.name}",
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blueGrey),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _departments.length,
                                    itemBuilder: (_, index) {
                                      final dept = _departments[index];
                                      return Card(
                                        elevation: 0,
                                        margin: const EdgeInsets.only(bottom: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                          side: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                          child: ListTile(
                                            leading: CircleAvatar(
                                              backgroundColor: Colors.blue.shade50,
                                              child: Icon(Icons.account_tree_outlined, color: Colors.blue.shade800),
                                            ),
                                            title: Text(
                                              dept.name,
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            subtitle: const Text("Academic Department"),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  tooltip: "Edit",
                                                  icon: const Icon(Icons.edit_outlined, color: Colors.orange),
                                                  onPressed: () => _showDepartmentDialog(department: dept),
                                                ),
                                                IconButton(
                                                  tooltip: "Threshold Settings",
                                                  icon: const Icon(Icons.settings_outlined, color: Colors.blue),
                                                  onPressed: () => _showMinimumDialog(dept),
                                                ),
                                                IconButton(
                                                  tooltip: "Delete",
                                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                                  onPressed: () => _confirmDelete(dept),
                                                ),
                                              ],
                                            ),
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
