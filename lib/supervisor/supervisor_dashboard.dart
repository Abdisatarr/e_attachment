import 'package:flutter/material.dart';
import '../services/supervisor_service.dart';
import '../models/profile.dart';
import 'supervisor_students_screen.dart';
import '../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'supervisor_settings_screen.dart';
import 'supervisor_notifications_screen.dart';
import 'supervisor_analytics_screen.dart';

class SupervisorDashboard extends StatefulWidget {
  final Profile profile;
  const SupervisorDashboard({super.key, required this.profile});

  @override
  State<SupervisorDashboard> createState() => _SupervisorDashboardState();
}

class _SupervisorDashboardState extends State<SupervisorDashboard> {
  final _service = SupervisorService();

  int assigned = 0;
  int supervised = 0;
  int pendingSupervision = 0;
  int checkedInThisWeek = 0;
  int notCheckedInThisWeek = 0;

  List<Map<String, dynamic>> checkedList = [];
  List<Map<String, dynamic>> notCheckedList = [];

  bool loading = true;
  bool error = false;
  bool logoutLoading = false;

  int currentWeek = 1;
  String semesterName = "";

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      loading = true;
      error = false;
    });

    try {
      final active = await _service.supabase
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      if (active != null) {
        semesterName = active['name'] ?? "Current Semester";
        currentWeek = _calculateCurrentWeek(DateTime.parse(active['start_date']));
      }

      final students = await _service.getAssignedStudents(widget.profile.id);
      final checked = await _service.getStudentsCheckedInThisWeek(widget.profile.id, currentWeek);
      final notChecked = await _service.getStudentsNotCheckedInThisWeek(widget.profile.id, currentWeek);

      if (mounted) {
        setState(() {
          assigned = students.length;
          supervised = students.where((s) => s['supervised'] == true).length;
          pendingSupervision = assigned - supervised;
          checkedInThisWeek = checked.length;
          notCheckedInThisWeek = notChecked.length;
          checkedList = checked;
          notCheckedList = notChecked;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  int _calculateCurrentWeek(DateTime startDate) {
    final now = DateTime.now();
    final diff = now.difference(startDate).inDays;
    final week = (diff ~/ 7) + 1;
    return week.clamp(1, 12);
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
            Text("Supervisor Guide"),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _guideStep("1", "Monitor Students", "View your assigned list to see which students are under your supervision for this semester."),
                _guideStep("2", "Track Check-ins", "The dashboard shows which students have performed their mandatory weekly check-in for Week $currentWeek."),
                _guideStep("3", "Visit & Supervise", "Plan industrial visits. Once a visit is done, mark the student as 'Supervised' in their details screen."),
                _guideStep("4", "Award Marks", "After the attachment period, ensure all final assessments are done and mark the student's status accordingly."),
                _guideStep("5", "Analytics", "Use the chart icon to see a visual breakdown of your supervision progress across all assigned students."),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Got it!")),
        ],
      ),
    );
  }

  Widget _guideStep(String step, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.blue.shade100,
            child: Text(step, style: TextStyle(color: Colors.blue.shade900, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(child: const Text("Cancel"), onPressed: () => Navigator.pop(context, false)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      setState(() => logoutLoading = true);
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Supervisor Dashboard", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.help_outline), tooltip: "Help Guide", onPressed: _showHelpDialog),
          IconButton(icon: const Icon(Icons.bar_chart), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorAnalyticsScreen(supervisorId: widget.profile.id)))),
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorNotificationsScreen(supervisorId: widget.profile.id)))),
          IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorSettingsScreen(profile: widget.profile)))),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: _loadingState(),
      ),
    );
  }

  Widget _loadingState() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error) return _buildErrorState();
    return _buildDashboardContent();
  }

  Widget _buildDashboardContent() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.blue.shade800, Colors.blue.shade600], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(backgroundColor: Colors.white24, child: Text(widget.profile.fullName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Welcome back,", style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14)),
                          Text(widget.profile.fullName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text("$semesterName • Week $currentWeek of 12", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          const Text("Performance Overview", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 1.4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _statCard("Assigned", assigned, Icons.group, Colors.blue),
              _statCard("Supervised", supervised, Icons.verified_user, Colors.green),
              _statCard("Pending", pendingSupervision, Icons.pending_actions, Colors.orange),
              _statCard("Check-ins", checkedInThisWeek, Icons.how_to_reg, Colors.teal),
            ],
          ),

          const SizedBox(height: 32),
          _buildActivitySection("Week $currentWeek Activity"),
          
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorStudentsScreen(supervisorId: widget.profile.id)));
                _loadStats();
              },
              icon: const Icon(Icons.people_outline),
              label: const Text("Manage Assigned Students", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade800, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), elevation: 0),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _statCard(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const Spacer(),
          Text(value.toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildActivitySection(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorStudentsScreen(supervisorId: widget.profile.id))),
              child: const Text("View All"),
            )
          ],
        ),
        const SizedBox(height: 12),
        if (checkedList.isEmpty && notCheckedList.isEmpty)
          const Center(child: Text("No student activity recorded this week", style: TextStyle(color: Colors.grey)))
        else ...[
          _activityCategory("Checked In", checkedList, Colors.green),
          const SizedBox(height: 12),
          _activityCategory("Not Checked In", notCheckedList, Colors.red),
        ],
      ],
    );
  }

  Widget _activityCategory(String label, List<Map<String, dynamic>> list, Color color) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text("$label (${list.length})", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        ...list.take(3).map((s) => _studentTile(s, color)),
        if (list.length > 3)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Text("and ${list.length - 3} more...", style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic)),
          ),
      ],
    );
  }

  Widget _studentTile(Map<String, dynamic> row, Color color) {
    final profile = row['profiles'] ?? {};
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
      child: ListTile(
        visualDensity: VisualDensity.compact,
        leading: CircleAvatar(radius: 16, backgroundColor: color.withOpacity(0.1), child: Icon(Icons.person, color: color, size: 16)),
        title: Text(profile['full_name'] ?? "Unknown Student", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(profile['reg_number'] ?? "---", style: const TextStyle(fontSize: 11)),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 12),
          const Text("Failed to load dashboard.", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _loadStats, child: const Text("Retry")),
        ],
      ),
    );
  }
}
