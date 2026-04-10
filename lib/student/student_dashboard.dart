import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../services/student_service.dart';
import '../services/auth_service.dart';
import '../services/eligibility_service.dart';
import '../services/academic_service.dart';

import '../auth/login_screen.dart';
import 'receipt_upload_screen.dart';
import 'attachment_details_screen.dart';
import 'student_profile_screen.dart';
import 'student_notifications_screen.dart';
import 'weekly_checkin_screen.dart';

class StudentDashboard extends StatefulWidget {
  final Profile profile;

  const StudentDashboard({super.key, required this.profile});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  final _studentService = StudentService();
  final _eligibilityService = EligibilityService();
  final _academicService = AcademicService();

  Map<String, dynamic>? _school;
  Map<String, dynamic>? _department;
  Map<String, dynamic>? _program;
  Map<String, dynamic>? _attachmentSemester;
  Map<String, dynamic>? _industrialDetails;
  Map<String, dynamic>? _academicAttachment;
  Map<String, dynamic>? _receipt;
  Map<String, dynamic>? _supervisorProfile;
  List<Map<String, dynamic>> _checkins = [];
  Map<String, dynamic>? _eligibilityResult;

  bool _loading = true;
  String? _error;
  bool _academicExpanded = false;
  bool _readinessExpanded = true;
  bool _detailsExpanded = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (widget.profile.schoolId != null) {
        _school = await _academicService.getSchoolById(widget.profile.schoolId!);
      }
      if (widget.profile.departmentId != null) {
        _department = await _academicService.getDepartmentById(widget.profile.departmentId!);
      }
      if (widget.profile.programId != null) {
        _program = await _academicService.getProgramById(widget.profile.programId!);
      }

      _attachmentSemester = await _studentService.getActiveAttachmentSemester();
      _industrialDetails = await _studentService.getIndustrialDetails(widget.profile.id);
      _academicAttachment = await _studentService.getAcademicAttachment(widget.profile.id);
      _receipt = await _studentService.getReceiptSubmission(widget.profile.id);

      if (_industrialDetails != null && _industrialDetails!['supervisor_id'] != null) {
        _supervisorProfile = await _studentService.getSupervisorProfile(_industrialDetails!['supervisor_id']);
      }

      _checkins = await _studentService.getWeeklyCheckins(widget.profile.id);
      _eligibilityResult = await _eligibilityService.checkEligibility(widget.profile.regNumber);

    } catch (e) {
      setState(() => _error = "Failed to load dashboard data. Please pull to refresh.");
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
            Text("Student Portal Guide"),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _guideStep("1", "Fee Payment", "Upload your payment receipt in the 'Attachment Readiness' section. Your payment must be verified by an admin before you can proceed."),
                _guideStep("2", "Eligibility Check", "The system automatically checks if your program and year of study are eligible for the current attachment cycle."),
                _guideStep("3", "Registration", "Once your payment is verified and you are eligible, click 'Complete Attachment Registration' to provide your company and supervisor details."),
                _guideStep("4", "Weekly Check-Ins", "During your 12-week attachment, you must perform a mandatory check-in every week via the 'Attachment Progress' section."),
                _guideStep("5", "Stay Updated", "Monitor the 'Notifications' icon for updates regarding your assignment and feedback from your academic supervisor."),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to log out of the portal?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
    }
  }

  int _completedWeeks() => _checkins.length;
  int _pendingWeeks() => 12 - _completedWeeks();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Portal Dashboard", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white),
            tooltip: "Portal Guide",
            onPressed: _showHelpDialog,
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentProfileScreen(profile: widget.profile))),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentNotificationsScreen(profile: widget.profile))),
          ),
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeHeader(),
                        const SizedBox(height: 24),
                        
                        if (_academicAttachment != null) ...[
                          _buildProgressSection(),
                          const SizedBox(height: 24),
                        ],

                        _buildReadinessSection(),
                        const SizedBox(height: 24),

                        _buildAcademicProfileSection(),
                        const SizedBox(height: 24),

                        if (_industrialDetails != null) ...[
                          _buildAttachmentDetailsSection(),
                          const SizedBox(height: 24),
                        ],

                        if (_supervisorProfile != null) ...[
                          _buildSupervisorSection(),
                          const SizedBox(height: 24),
                        ],
                        
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade800, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white24,
                child: Text(widget.profile.fullName[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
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
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const Icon(Icons.badge_outlined, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(widget.profile.regNumber, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    final int completed = _completedWeeks();
    final double percent = (completed / 12).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, color: Colors.blue, size: 24),
              const SizedBox(width: 12),
              const Text("Attachment Progress", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text("${(percent * 100).toInt()}%", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 10,
              backgroundColor: Colors.blue.shade50,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade700),
            ),
          ),
          const SizedBox(height: 12),
          Text("$completed of 12 weeks verified by check-ins", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WeeklyCheckInScreen(profile: widget.profile))).then((_) => _loadData()),
              icon: const Icon(Icons.calendar_month),
              label: const Text("Perform Weekly Check-In"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade800,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadinessSection() {
    if (_attachmentSemester == null) return const SizedBox.shrink();

    final bool registered = _academicAttachment != null;
    final bool eligibleOk = _eligibilityResult?['ok'] == true;
    final bool hasReceipt = _receipt != null;
    final bool paymentVerified = _receipt?['payment_verified'] == true;

    return _buildCollapsibleCard(
      title: "Attachment Readiness",
      icon: Icons.assignment_turned_in_outlined,
      color: Colors.indigo,
      isExpanded: _readinessExpanded,
      onToggle: () => setState(() => _readinessExpanded = !_readinessExpanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_attachmentSemester!['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueGrey)),
          const SizedBox(height: 16),
          _readinessRow("Fee Payment", hasReceipt ? (paymentVerified ? "Approved" : "Pending") : "Not Submitted", 
            hasReceipt ? (paymentVerified ? Colors.green : Colors.orange) : Colors.red, Icons.payments_outlined),
          const SizedBox(height: 12),
          _readinessRow("Eligibility", eligibleOk ? "Verified" : "Pending Requirements", 
            eligibleOk ? Colors.green : Colors.red, Icons.verified_user_outlined),
          const SizedBox(height: 12),
          _readinessRow("Registration", registered ? "Completed" : "Action Required", 
            registered ? Colors.green : Colors.blue, Icons.how_to_reg_outlined),
          
          const SizedBox(height: 20),
          if (!registered) ...[
            if (!hasReceipt)
              _actionButton("Upload Fee Receipt", Icons.upload_file, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptUploadScreen(profile: widget.profile))).then((_) => _loadData()))
            else if (paymentVerified && eligibleOk)
              _actionButton("Complete Attachment Registration", Icons.edit_note, () => Navigator.push(context, MaterialPageRoute(builder: (_) => AttachmentDetailsScreen(profile: widget.profile))).then((_) => _loadData()))
            else if (!paymentVerified)
              const Center(child: Text("Awaiting payment verification...", style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)))
          ] else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade100)),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                  SizedBox(width: 8),
                  Text("Registration Process Completed", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAcademicProfileSection() {
    return _buildCollapsibleCard(
      title: "Academic Profile",
      icon: Icons.school_outlined,
      color: Colors.blue,
      isExpanded: _academicExpanded,
      onToggle: () => setState(() => _academicExpanded = !_academicExpanded),
      child: Column(
        children: [
          _academicItem("School", _school?['name'] ?? "N/A"),
          const SizedBox(height: 12),
          _academicItem("Department", _department?['name'] ?? "N/A"),
          const SizedBox(height: 12),
          _academicItem("Program", _program?['name'] ?? "N/A"),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _academicItem("Year of Study", "Year ${widget.profile.yearOfStudy ?? 'N/A'}")),
              const SizedBox(width: 12),
              Expanded(child: _academicItem("Current Semester", "Sem ${widget.profile.currentSemester ?? 'N/A'}")),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentDetailsSection() {
    return _buildCollapsibleCard(
      title: "Attachment Details",
      icon: Icons.business_outlined,
      color: Colors.teal,
      isExpanded: _detailsExpanded,
      onToggle: () => setState(() => _detailsExpanded = !_detailsExpanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow("Company Name", _industrialDetails!['company_name']),
          _infoRow("Attachment Location", _industrialDetails!['attachment_location']),
          _infoRow("Industrial Supervisor", _industrialDetails!['industrial_supervisor_name']),
          _infoRow("Duration", "${_formatDate(_industrialDetails!['start_date'])} – ${_formatDate(_industrialDetails!['end_date'])}"),
        ],
      ),
    );
  }

  Widget _buildSupervisorSection() {
    return _buildCollapsibleCard(
      title: "Assigned Supervisor",
      icon: Icons.supervisor_account_outlined,
      color: Colors.purple,
      isExpanded: true,
      onToggle: () {},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow("Name", _supervisorProfile!['full_name']),
          _infoRow("Email", _supervisorProfile!['email']),
          _infoRow("Contact", _supervisorProfile!['phone_number'] ?? "Not available"),
        ],
      ),
    );
  }

  Widget _buildCollapsibleCard({required String title, required IconData icon, required Color color, required bool isExpanded, required VoidCallback onToggle, required Widget child}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            InkWell(
              onTap: onToggle,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: Colors.grey),
                ],
              ),
            ),
            if (isExpanded) ...[
              const SizedBox(height: 20),
              child,
            ],
          ],
        ),
      ),
    );
  }

  Widget _readinessRow(String label, String status, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _academicItem(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text("$label:", style: TextStyle(color: Colors.grey.shade600, fontSize: 13))),
          Expanded(child: Text(value ?? "Not provided", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
        ],
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade800,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return "N/A";
    try {
      final d = DateTime.parse(date.toString());
      return "${d.day}/${d.month}/${d.year}";
    } catch (e) {
      return date.toString();
    }
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _loadData, child: const Text("Retry")),
        ],
      ),
    );
  }
}
