import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supervisor_service.dart';
import 'supervisor_student_profile.dart';

class SupervisorStudentsScreen extends StatefulWidget {
  final String supervisorId;
  const SupervisorStudentsScreen({super.key, required this.supervisorId});

  @override
  State<SupervisorStudentsScreen> createState() =>
      _SupervisorStudentsScreenState();
}

class _SupervisorStudentsScreenState extends State<SupervisorStudentsScreen> {
  final _service = SupervisorService();

  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  
  bool _loading = true;
  bool _actionLoading = false;
  String? _errorMessage;

  String _searchQuery = "";
  String _statusFilter = "all"; // all, pending, supervised, graded

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final data = await _service.getAssignedStudents(widget.supervisorId);
      if (mounted) {
        setState(() {
          _allStudents = data;
          _applyFilters();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Failed to load assigned students.";
          _loading = false;
        });
      }
    }
  }

  void _applyFilters() {
    List<Map<String, dynamic>> temp = [..._allStudents];

    // Status Filter
    if (_statusFilter == "supervised") {
      temp = temp.where((s) => s['supervised'] == true).toList();
    } else if (_statusFilter == "pending") {
      temp = temp.where((s) => s['supervised'] != true).toList();
    } else if (_statusFilter == "graded") {
      temp = temp.where((s) => s['marks_awarded'] == true).toList();
    }

    // Search Filter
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

  Future<void> _handleAction(
      Future<void> Function() action, String successMessage) async {
    setState(() => _actionLoading = true);

    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.green,
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Action failed. Please try again."),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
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
        title: const Text("Assigned Students", 
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? _buildErrorView()
                      : _filteredStudents.isEmpty
                          ? _buildEmptyView()
                          : ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: _filteredStudents.length,
                              itemBuilder: (context, index) {
                                final row = _filteredStudents[index];
                                return _StudentCard(
                                  studentData: row,
                                  actionLoading: _actionLoading,
                                  onMarkSupervised: () => _handleAction(
                                    () => _service.markSupervised(row['student_id']),
                                    "Visit marked as completed.",
                                  ),
                                  onAwardMarks: () => _handleAction(
                                    () => _service.markMarksAwarded(row['student_id']),
                                    "Marks finalized successfully.",
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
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
          const SizedBox(height: 8),
          TextField(
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: "Search by name or reg number...",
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
                _filterChip("pending", "Pending Visit"),
                _filterChip("supervised", "Supervised"),
                _filterChip("graded", "Graded"),
              ],
            ),
          ),
        ],
      ),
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
          Text(_errorMessage!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
          const Text("No matching students found", 
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          const Text("Try adjusting your filters or search query.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final bool actionLoading;
  final VoidCallback onMarkSupervised;
  final VoidCallback onAwardMarks;

  const _StudentCard({
    required this.studentData,
    required this.actionLoading,
    required this.onMarkSupervised,
    required this.onAwardMarks,
  });

  @override
  Widget build(BuildContext context) {
    final profile = studentData['profiles'] ?? {};
    final bool supervised = studentData['supervised'] == true;
    final bool rewarded = studentData['marks_awarded'] == true;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SupervisorStudentProfileScreen(studentData: studentData),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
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
                    child: Text(profile['full_name']?[0] ?? "S", 
                      style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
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
                  if (rewarded)
                    const Icon(Icons.stars_rounded, color: Colors.purple, size: 24),
                ],
              ),
              const Divider(height: 32),
              
              Row(
                children: [
                  _statusBadge(supervised ? "SUPERVISED" : "PENDING VISIT", supervised ? Colors.green : Colors.amber),
                  const SizedBox(width: 8),
                  _statusBadge(rewarded ? "GRADED" : "UNGRADED", rewarded ? Colors.purple : Colors.grey),
                ],
              ),
              
              const SizedBox(height: 16),
              _academicInfo(profile),
              const SizedBox(height: 20),
              
              _buildContactShortcuts(profile['phone_number'], profile['email']),
              
              const SizedBox(height: 20),
              if (!supervised || !rewarded) ...[
                const Text("QUICK ACTIONS", 
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (!supervised)
                      Expanded(
                        child: _actionBtn("Mark Visit", Icons.check_circle_outline, Colors.blue.shade800, onMarkSupervised),
                      ),
                    if (supervised && !rewarded)
                      Expanded(
                        child: _actionBtn("Award Marks", Icons.grade_outlined, Colors.green.shade700, onAwardMarks),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _academicInfo(Map<String, dynamic> profile) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_outlined, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "${profile['programs']?['name'] ?? 'General Program'} • Year ${profile['year_of_study']}",
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactShortcuts(String? phone, String? email) {
    return Row(
      children: [
        _contactIcon(Icons.phone_outlined, Colors.green, () => _launch("tel:$phone")),
        const SizedBox(width: 12),
        _contactIcon(Icons.email_outlined, Colors.blue, () => _launch("mailto:$email")),
        const SizedBox(width: 12),
        _contactIcon(Icons.message_outlined, Colors.teal, () => _launch("sms:$phone")),
      ],
    );
  }

  Widget _contactIcon(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: actionLoading ? null : onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }
}
