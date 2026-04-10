import 'package:flutter/material.dart';
import '../services/admin_service.dart';

// Screens
import 'academic_management_screen.dart';
import 'attachment_semesters_screen.dart';
import 'registration_windows_screen.dart';
import 'admin_payments_screen.dart';
import 'admin_supervisor_assignment_screen.dart';
import 'semester_stats_screen.dart';
import 'admin_supervisors_screen.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';
import '../auth/login_screen.dart';

class AdminDashboard extends StatefulWidget {
  final Profile profile;
  const AdminDashboard({super.key, required this.profile});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _adminService = AdminService();

  Map<String, dynamic>? _activeSemester;
  Map<String, int>? _stats;
  bool _loading = true;
  bool _error = false;
  bool _logoutLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final sem = await _adminService.getActiveAttachmentSemester();
      _activeSemester = sem;
      
      if (sem != null) {
        _stats = await _adminService.getSemesterStats(sem['id']);
      }
    } catch (e) {
      _error = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.auto_stories, color: Colors.blue),
            SizedBox(width: 10),
            Text("Admin System Guide"),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _guideStep("1", "Setup Structure", "Go to 'Academic Management' to create Schools, Departments, and Programs. This is the foundation of the system."),
                _guideStep("2", "Create Semester", "Use 'Attachment Semesters' to define a new attachment period (e.g., Summer 2024)."),
                _guideStep("3", "Open Registration", "Once a semester is active, use 'Registration Windows' to allow specific students to apply."),
                _guideStep("4", "Verify Payments", "Monitor 'Payment Verification' to approve student receipts so they can proceed to placement."),
                _guideStep("5", "Assign Supervisors", "Finally, use 'Supervisor Assignment' to link students with their academic supervisors."),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Got it, thanks!"),
          ),
        ],
      ),
    );
  }

  Widget _guideStep(String step, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: Colors.blue.shade100,
            child: Text(step, style: TextStyle(color: Colors.blue.shade900, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
            child: const Text("Cancel"),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    setState(() => _logoutLoading = true);
    await AuthService().signOut();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _dashboardTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue.shade800,
        title: const Text("Admin Dashboard", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            tooltip: "System Guide",
            onPressed: _showHelpDialog,
          ),
          _logoutLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(width: 20, height: 20, 
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                  ),
                )
              : IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: _logout,
                ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text("Oops! Something went wrong", 
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const Text("Could not load dashboard data"),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _loadDashboardData,
                          icon: const Icon(Icons.refresh),
                          label: const Text("Try Again"),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // WELCOME SECTION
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
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.white24,
                                    child: Text(widget.profile.fullName[0], 
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Welcome back,",
                                          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                                        ),
                                        Text(
                                          widget.profile.fullName,
                                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _activeSemester == null
                                            ? "No active attachment semester"
                                            : "Active: ${_activeSemester!['name']}",
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // GUIDANCE IF NO SEMESTER
                        if (_activeSemester == null) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.amber.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.lightbulb_outline, color: Colors.amber.shade900),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Next Step: Create a Semester", 
                                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade900)),
                                      const Text("To begin operations, you must first create and activate an attachment semester.",
                                        style: TextStyle(fontSize: 12)),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttachmentSemestersScreen())),
                                  child: const Text("Go"),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (_activeSemester != null && _stats != null) ...[
                          _sectionHeader("Quick Statistics"),
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            childAspectRatio: 1.6,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            children: [
                              _statCard("Registered", "${_stats!['registered']}", Icons.people, Colors.blue),
                              _statCard("Paid", "${_stats!['paid']}", Icons.check_circle, Colors.green),
                              _statCard("Supervised", "${_stats!['supervised']}", Icons.verified_user, Colors.orange),
                              _statCard("Rewarded", "${_stats!['rewarded']}", Icons.emoji_events, Colors.purple),
                            ],
                          ),
                        ],

                        _sectionHeader("Academic Management"),
                        _dashboardTile(
                          title: "University Structure",
                          subtitle: "Manage schools, departments, and programs",
                          icon: Icons.account_balance,
                          color: Colors.indigo,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AcademicManagementScreen())),
                        ),

                        _sectionHeader("Attachment Cycles"),
                        _dashboardTile(
                          title: "Attachment Semesters",
                          subtitle: "Set up and manage attachment periods",
                          icon: Icons.event_repeat,
                          color: Colors.blue,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttachmentSemestersScreen())),
                        ),
                        _dashboardTile(
                          title: "Registration Windows",
                          subtitle: "Open/close registration for specific groups",
                          icon: Icons.door_front_door,
                          color: Colors.amber.shade700,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationWindowsScreen())),
                        ),
                        _dashboardTile(
                          title: "Detailed Statistics",
                          subtitle: "In-depth analytics for current semester",
                          icon: Icons.analytics,
                          color: Colors.deepPurple,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SemesterStatsScreen())),
                        ),

                        _sectionHeader("Daily Operations"),
                        _dashboardTile(
                          title: "Supervisors",
                          subtitle: "Invite, manage, and monitor supervisors",
                          icon: Icons.people_alt,
                          color: Colors.blueGrey.shade700,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AdminSupervisorsScreen()),
                          ),
                        ),
                        _dashboardTile(
                          title: "Payment Verification",
                          subtitle: "Review and approve student fee receipts",
                          icon: Icons.receipt_long,
                          color: Colors.teal,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPaymentsScreen())),
                        ),
                        _dashboardTile(
                          title: "Supervisor Assignment",
                          subtitle: "Assign academic supervisors to students",
                          icon: Icons.supervisor_account,
                          color: Colors.blueGrey,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSupervisorAssignmentScreen())),
                        ),
                        
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
      ),
    );
  }
}
