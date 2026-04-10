import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../services/academic_service.dart';
import '../models/school.dart';
import '../models/department.dart';
import '../models/program.dart';

class AdminSupervisorsScreen extends StatefulWidget {
  const AdminSupervisorsScreen({super.key});

  @override
  State<AdminSupervisorsScreen> createState() => _AdminSupervisorsScreenState();
}

class _AdminSupervisorsScreenState extends State<AdminSupervisorsScreen> {
  final _adminService = AdminService();
  final _academicService = AcademicService();

  bool _loading = true;
  bool _error = false;
  bool _inviting = false;

  List<Map<String, dynamic>> _allSupervisors = [];
  List<Map<String, dynamic>> _filteredSupervisors = [];

  String _searchQuery = "";
  String _statusFilter = "all"; // all, active, pending, disabled

  @override
  void initState() {
    super.initState();
    _loadSupervisors();
  }

  Future<void> _loadSupervisors() async {
    if (!mounted) return;

    print("📌 _loadSupervisors() called");

    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      print("📌 Calling AdminService.getSupervisors()...");
      final data = await _adminService.getSupervisors();

      print("📌 getSupervisors() returned ${data.length} rows");
      print("📄 Raw supervisor data:");
      for (var row in data) {
        print("   → $row");
      }

      if (mounted) {
        setState(() {
          _allSupervisors = data;
          print("📌 Applying filters...");
          _applyFilters();
          print("📌 Filters applied. Visible supervisors: ${_filteredSupervisors.length}");
          _loading = false;
        });
      }
    } catch (e, st) {
      print("❌ ERROR in _loadSupervisors(): $e");
      print("❌ STACKTRACE: $st");

      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    }
  }

  void _applyFilters() {
    List<Map<String, dynamic>> temp = [..._allSupervisors];

    // Status Filter Logic
    if (_statusFilter != "all") {
      temp = temp.where((s) {
        final isActive = s['auth_id'] != null;
        final isDisabled = s['disabled'] == true;
        
        if (_statusFilter == "disabled") return isDisabled;
        if (_statusFilter == "active") return isActive && !isDisabled;
        if (_statusFilter == "pending") return !isActive && !isDisabled;
        return true;
      }).toList();
    }

    // Search Filter
    if (_searchQuery.isNotEmpty) {
      temp = temp.where((s) {
        final name = (s['full_name'] ?? "").toString().toLowerCase();
        final email = (s['email'] ?? "").toString().toLowerCase();
        return name.contains(_searchQuery.toLowerCase()) || 
               email.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    setState(() => _filteredSupervisors = temp);
  }

  // ===========================================================================
  // INVITE SUPERVISOR DIALOG
  // ===========================================================================

  Future<void> _showInviteDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    School? selectedSchool;
    Department? selectedDepartment;
    ProgramModel? selectedProgram;

    List<School> schools = [];
    List<Department> departments = [];
    List<ProgramModel> programs = [];

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: !_inviting,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            Future<void> loadSchools() async {
              if (schools.isNotEmpty) return;
              final data = await _academicService.getSchools();
              setLocalState(() => schools = data);
            }

            Future<void> loadDepartments(String schoolId) async {
              final data = await _academicService.getDepartments(schoolId);
              setLocalState(() {
                departments = data;
                selectedDepartment = null;
                programs = [];
                selectedProgram = null;
              });
            }

            Future<void> loadPrograms(String departmentId) async {
              final data = await _academicService.getPrograms(departmentId);
              setLocalState(() {
                programs = data;
                selectedProgram = null;
              });
            }

            loadSchools();

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Invite New Supervisor", style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Invitation links are sent to the provided work email.", 
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: _inputDecoration("Full Name", Icons.person_outline),
                        validator: (v) => v == null || v.trim().isEmpty ? "Required" : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: emailCtrl,
                        decoration: _inputDecoration("Work Email", Icons.email_outlined),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@')) ? "Enter valid email" : null,
                      ),
                      const SizedBox(height: 24),
                      DropdownButtonFormField<School>(
                        value: selectedSchool,
                        decoration: _inputDecoration("School", Icons.account_balance_outlined),
                        items: schools.map((s) => DropdownMenuItem(value: s, child: Text(s.name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (value) {
                          setLocalState(() {
                            selectedSchool = value;
                            selectedDepartment = null;
                            selectedProgram = null;
                            departments = [];
                            programs = [];
                          });
                          if (value != null) loadDepartments(value.id);
                        },
                        validator: (v) => v == null ? "Required" : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<Department>(
                        value: selectedDepartment,
                        decoration: _inputDecoration("Department", Icons.account_tree_outlined),
                        items: departments.map((d) => DropdownMenuItem(value: d, child: Text(d.name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (value) {
                          setLocalState(() {
                            selectedDepartment = value;
                            selectedProgram = null;
                            programs = [];
                          });
                          if (value != null) loadPrograms(value.id);
                        },
                        validator: (v) => v == null ? "Required" : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<ProgramModel>(
                        value: selectedProgram,
                        decoration: _inputDecoration("Program (Optional)", Icons.menu_book_outlined),
                        items: programs.map((p) => DropdownMenuItem(value: p, child: Text(p.name, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (value) => setLocalState(() => selectedProgram = value),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: _inviting ? null : () => Navigator.pop(ctx), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: _inviting ? null : () async {
                    if (!formKey.currentState!.validate()) return;
                    setState(() => _inviting = true);
                    setLocalState(() {});
                    try {
                      await _adminService.inviteSupervisor(
                        fullName: nameCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        schoolId: selectedSchool!.id,
                        departmentId: selectedDepartment!.id,
                        programId: selectedProgram?.id,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invitation sent!"), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating));
                        Navigator.pop(ctx);
                        _loadSupervisors();
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating));
                      }
                    } finally {
                      if (mounted) {
                        setState(() => _inviting = false);
                        setLocalState(() {});
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade800, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  child: _inviting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Send Invite", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Supervisor Management", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showInviteDialog,
        backgroundColor: Colors.blue.shade800,
        icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
        label: const Text("Invite Supervisor", style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          _buildFilterHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadSupervisors,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error
                      ? _buildErrorView()
                      : _filteredSupervisors.isEmpty
                          ? _buildEmptyView()
                          : ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: _filteredSupervisors.length,
                              itemBuilder: (context, index) {
                                final s = _filteredSupervisors[index];
                                final isActive = s['auth_id'] != null;
                                final isDisabled = s['disabled'] == true;
                                final invitation = s['invitations'] as Map<String, dynamic>?;

                                String status = "Invited";
                                Color statusColor = Colors.orange;

                                if (isDisabled) {
                                  status = "Disabled";
                                  statusColor = Colors.red;
                                } else if (isActive) {
                                  status = "Active";
                                  statusColor = Colors.green;
                                } else if (invitation != null) {
                                  final expires = DateTime.tryParse(invitation['expires_at'] ?? "");
                                  if (expires != null && expires.isBefore(DateTime.now())) {
                                    status = "Expired";
                                    statusColor = Colors.grey;
                                  }
                                }
                                return _SupervisorCard(
                                  data: s,
                                  status: status,
                                  statusColor: statusColor,
                                  onRefresh: _loadSupervisors,
                                  adminService: _adminService,
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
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
              hintText: "Search by name or email...",
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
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
                _statusChip("all", "All Staff"),
                _statusChip("active", "Active"),
                _statusChip("pending", "Pending"),
                _statusChip("disabled", "Disabled"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String key, String label) {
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
          fontSize: 12,
        ),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
          const Text("Could not load supervisors", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          TextButton(onPressed: _loadSupervisors, child: const Text("Retry")),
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
          const Text("No staff found", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
          const Text("Invite staff members to start supervising.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _SupervisorCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String status;
  final Color statusColor;
  final VoidCallback onRefresh;
  final AdminService adminService;

  const _SupervisorCard({
    required this.data,
    required this.status,
    required this.statusColor,
    required this.onRefresh,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    final bool isActive = data['auth_id'] != null;
    final bool isDisabled = data['disabled'] == true;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: statusColor.withOpacity(0.1),
                  child: Icon(Icons.person_outline, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['full_name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(data['email'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                _statusBadge(),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                const Icon(Icons.school_outlined, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "${data['school']?['name'] ?? 'No School'} • ${data['department']?['name'] ?? 'No Dept'}",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _buildActions(context, isActive, isDisabled),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(status.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
    );
  }

  Widget _buildActions(BuildContext context, bool isActive, bool isDisabled) {
    final invitation = data['invitations'] as Map<String, dynamic>?;
    final bool inviteUsed = invitation?['used'] == true;
    final bool inviteExpired = invitation?['expires_at'] != null &&
        DateTime.tryParse(invitation!['expires_at'])!.isBefore(DateTime.now());

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // RESEND INVITE
        if (!isActive && !isDisabled && !inviteUsed && !inviteExpired)
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.orange, size: 20),
            tooltip: "Resend Invite",
            onPressed: () async {
              try {
                await adminService.resendSupervisorInvite(data['id']);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Invite Resent"),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                onRefresh();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Failed: $e"),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),

        // ENABLE / DISABLE
        IconButton(
          icon: Icon(
            isDisabled ? Icons.check_circle_outline : Icons.block,
            color: isDisabled ? Colors.green : Colors.red,
            size: 20,
          ),
          tooltip: isDisabled ? "Enable" : "Disable",
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(isDisabled ? "Enable Supervisor" : "Disable Supervisor"),
                content: Text("Are you sure you want to ${isDisabled ? 'enable' : 'disable'} this account?"),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Confirm")),
                ],
              ),
            );

            if (confirm == true) {
              if (isDisabled) {
                await adminService.enableSupervisor(data['id']);
              } else {
                await adminService.disableSupervisor(data['id']);
              }
              onRefresh();
            }
          },
        ),
      ],
    );
  }
}
