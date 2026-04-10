import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../services/supervisor_service.dart';
import '../services/academic_service.dart';

class AdminSupervisorAssignmentScreen extends StatefulWidget {
  const AdminSupervisorAssignmentScreen({super.key});

  @override
  State<AdminSupervisorAssignmentScreen> createState() =>
      _AdminSupervisorAssignmentScreenState();
}

class _AdminSupervisorAssignmentScreenState
    extends State<AdminSupervisorAssignmentScreen> {
  final _adminService = AdminService();
  final _supervisorService = SupervisorService();
  final _academicService = AcademicService();

  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  List<Map<String, dynamic>> _supervisors = [];

  bool _loading = true;
  bool _error = false;
  bool _actionLoading = false;

  String _searchQuery = "";
  String _statusFilter = "all"; // all, assigned, pending

  Map<String, String?> selectedSupervisors = {};
  Map<String, int> supervisorLoad = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      // CLEAR FIRST — prevents stale state issues
      selectedSupervisors.clear();
      supervisorLoad.clear();

      print("🔵 STARTING LOAD...");

      final students = await _adminService.getStudentsWithAttachments();
      final supervisors = await _adminService.getSupervisors();

      print("📌 STUDENTS LOADED: ${students.length}");
      if (students.isNotEmpty) {
        print("📌 FIRST STUDENT: ${students.first}");
      } else {
        print("⚠️ NO STUDENTS RETURNED FROM API");
      }

      print("📌 SUPERVISORS LOADED: ${supervisors.length}");
      if (supervisors.isNotEmpty) {
        print("📌 FIRST SUPERVISOR: ${supervisors.first}");
      } else {
        print("⚠️ NO SUPERVISORS RETURNED FROM API");
      }

      // Count supervisor load
      for (var s in supervisors) {
        supervisorLoad[s['id']] = 0;
      }
      for (var st in students) {
        if (st['supervisor_id'] != null) {
          supervisorLoad[st['supervisor_id']] =
              (supervisorLoad[st['supervisor_id']] ?? 0) + 1;
        }
      }

      _allStudents = students;
      _supervisors = supervisors;

      for (var row in students) {
        selectedSupervisors[row['student_id']] =
            row['supervisor_id']?.toString();
      }

      print("📌 SELECTED SUPERVISORS MAP: $selectedSupervisors");

      _applyFilters();
    } catch (e) {
      print("🔥 LOAD ERROR: $e");
      _error = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    List<Map<String, dynamic>> temp = [..._allStudents];

    if (_statusFilter == "assigned") {
      temp = temp.where((s) => s['supervisor_id'] != null).toList();
    } else if (_statusFilter == "pending") {
      temp = temp.where((s) => s['supervisor_id'] == null).toList();
    }

    if (_searchQuery.isNotEmpty) {
      temp = temp.where((s) {
        final profile = s['profiles'] ?? {};
        final name = (profile['full_name'] ?? "").toString().toLowerCase();
        final reg = (profile['reg_number'] ?? "").toString().toLowerCase();
        return name.contains(_searchQuery.toLowerCase()) || 
               reg.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    setState(() => _filteredStudents = temp);
  }

  Future<void> _updateSupervisor(
      String studentId,
      String supervisorId,
      String studentName,
      ) async {
    setState(() => _actionLoading = true);

    try {
      await _adminService.assignSupervisorToStudent(studentId, supervisorId);

      await _supervisorService.createNotification(
        targetUserId: supervisorId,
        message: "A new student has been assigned to you: $studentName.",
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Supervisor updated successfully"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to update supervisor"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Supervisor Assignment", 
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        elevation: 0,
        backgroundColor: Colors.blue.shade800,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            decoration: BoxDecoration(
              color: Colors.blue.shade800,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                TextField(
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: "Search student by name or reg number...",
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) {
                    _searchQuery = v;
                    _applyFilters();
                  },
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip("all", "All Students"),
                      _filterChip("assigned", "Assigned"),
                      _filterChip("pending", "Pending"),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error
                      ? _buildErrorView()
                      : _filteredStudents.isEmpty
                          ? _buildEmptyView()
                          : _buildListView(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _filteredStudents.length,
      itemBuilder: (context, index) {
        final studentRow = _filteredStudents[index];
        final profile = studentRow['profiles'] ?? {};
        final studentId = studentRow['student_id'];
        final assigned = studentRow['supervisor_id'] != null;
        
        final currentSupervisorId = selectedSupervisors[studentId];
        
        // Match supervisors: Prefer same department, then same school, then others.
        List<Map<String, dynamic>> matchedSupervisors = [..._supervisors];
        matchedSupervisors.sort((a, b) {
           bool sameDeptA = a['department_id'] == studentRow['profiles']['department_id'];
           bool sameDeptB = b['department_id'] == studentRow['profiles']['department_id'];
           if (sameDeptA && !sameDeptB) return -1;
           if (!sameDeptA && sameDeptB) return 1;

           bool sameSchoolA = a['school_id'] == studentRow['profiles']['school_id'];
           bool sameSchoolB = b['school_id'] == studentRow['profiles']['school_id'];
           if (sameSchoolA && !sameSchoolB) return -1;
           if (!sameSchoolA && sameSchoolB) return 1;

           return 0;
        });

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.blue.shade50,
                      radius: 26,
                      child: Icon(Icons.person, color: Colors.blue.shade800),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile['full_name'] ?? "Unknown Student",
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            profile['reg_number'] ?? "---",
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    _statusBadge(assigned),
                  ],
                ),
                const Divider(height: 32),
                const Text(
                  "ASSIGN ACADEMIC SUPERVISOR",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: currentSupervisorId,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  hint: const Text("Select Supervisor", style: TextStyle(fontSize: 14)),
                  items: matchedSupervisors.map((s) {
                    final load = supervisorLoad[s['id']] ?? 0;
                    final isSameDept = s['department_id'] == studentRow['profiles']['department_id'];

                    return DropdownMenuItem<String>(
                      value: s['id'].toString(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,   // ⭐ REQUIRED FIX
                        children: [
                          Flexible(                       // ⭐ REPLACES Expanded
                            fit: FlexFit.loose,
                            child: Text(
                              s['full_name'],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSameDept ? FontWeight.bold : FontWeight.normal,
                                color: isSameDept ? Colors.blue.shade900 : Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,   // ⭐ Prevents overflow
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: load > 5 ? Colors.orange.shade50 : Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              "Load: $load",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: load > 5 ? Colors.orange.shade800 : Colors.green.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedSupervisors[studentId] = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (selectedSupervisors[studentId] == null || _actionLoading)
                        ? null
                        : () async {
                            final supId = selectedSupervisors[studentId]!;
                            final confirm = await _showConfirmDialog(profile['full_name']);
                            if (confirm == true) {
                              _updateSupervisor(studentId, supId, profile['full_name']);
                            }
                          },
                    icon: _actionLoading 
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.assignment_ind_outlined),
                    label: Text(assigned ? "Change Assignment" : "Assign Supervisor"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterChip(String key, String label) {
    final isSelected = _statusFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (v) {
          setState(() {
            _statusFilter = key;
            _applyFilters();
          });
        },
        selectedColor: Colors.blue.shade600,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.blue.shade800,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _statusBadge(bool assigned) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (assigned ? Colors.green : Colors.amber).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (assigned ? Colors.green : Colors.amber).withOpacity(0.2)),
      ),
      child: Text(
        assigned ? "ASSIGNED" : "PENDING",
        style: TextStyle(
          color: assigned ? Colors.green.shade800 : Colors.amber.shade900,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<bool?> _showConfirmDialog(String? name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Confirm Assignment"),
        content: Text("Do you want to assign this supervisor to $name?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade800,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text("Oops! Something went wrong", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text("We couldn't load the assignment data."),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text("Retry"),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text("No Students Found", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
          const Text("There are no student attachments to assign in this cycle.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
