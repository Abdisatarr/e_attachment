import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/supervisor_service.dart';
import 'supervisor_weekly_checkins.dart';

class SupervisorStudentProfileScreen extends StatefulWidget {
  final Map<String, dynamic> studentData;

  const SupervisorStudentProfileScreen({
    super.key,
    required this.studentData,
  });

  @override
  State<SupervisorStudentProfileScreen> createState() =>
      _SupervisorStudentProfileScreenState();
}

class _SupervisorStudentProfileScreenState
    extends State<SupervisorStudentProfileScreen> {
  final _service = SupervisorService();
  bool actionLoading = false;

  Future<void> _markSupervised() async {
    final confirm = await _showConfirmDialog("Confirm Supervision", "Mark industrial visit as completed for this student?");
    if (confirm != true) return;

    setState(() => actionLoading = true);
    try {
      await _service.markSupervised(widget.studentData['student_id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Supervision completed successfully"), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
        );
        setState(() {
          widget.studentData['supervised'] = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to update status"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> _markMarksAwarded() async {
    final confirm = await _showConfirmDialog("Confirm Assessment", "Have you finalized all marks for this student?");
    if (confirm != true) return;

    setState(() => actionLoading = true);
    try {
      await _service.markMarksAwarded(widget.studentData['student_id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Marks finalized successfully"), backgroundColor: Colors.purple, behavior: SnackBarBehavior.floating),
        );
        setState(() {
          widget.studentData['marks_awarded'] = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to award marks"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<void> _sendNotification() async {
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Send Portal Message", style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: InputDecoration(
            hintText: "Enter your message to the student...",
            filled: true,
            fillColor: Colors.grey.shade50,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text("Send Message"),
          ),
        ],
      ),
    );

    if (message == null || message.isEmpty) return;

    setState(() => actionLoading = true);
    try {
      await _service.createNotification(
        targetUserId: widget.studentData['student_id'],
        message: message,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Message sent to student inbox"), backgroundColor: Colors.blue, behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to send message"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => actionLoading = false);
    }
  }

  Future<bool?> _showConfirmDialog(String title, String content) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade800, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.studentData['profiles'] ?? {};
    final bool isSupervised = widget.studentData['supervised'] == true;
    final bool marksAwarded = widget.studentData['marks_awarded'] == true;

    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Student Details", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: actionLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeader(profile, isSupervised, marksAwarded),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle("Quick Actions"),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _actionCard(Icons.verified_user_outlined, "Supervise", isSupervised ? Colors.green : Colors.blue, isSupervised, _markSupervised)),
                            const SizedBox(width: 12),
                            Expanded(child: _actionCard(Icons.grade_outlined, "Award Marks", marksAwarded ? Colors.purple : Colors.indigo, marksAwarded, _markMarksAwarded)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _actionCard(Icons.calendar_month_outlined, "Check-ins", Colors.teal, false, () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => SupervisorWeeklyCheckInsScreen(studentId: widget.studentData['student_id'])));
                            })),
                            const SizedBox(width: 12),
                            Expanded(child: _actionCard(Icons.send_outlined, "Message", Colors.orange, false, _sendNotification)),
                          ],
                        ),
                        
                        const SizedBox(height: 32),
                        _sectionTitle("Academic Profile"),
                        const SizedBox(height: 12),
                        _buildInfoCard([
                          _infoRow(Icons.school_outlined, "School", profile['schools']?['name']),
                          _infoRow(Icons.business_outlined, "Department", profile['departments']?['name']),
                          _infoRow(Icons.menu_book_outlined, "Program", profile['programs']?['name']),
                          _infoRow(Icons.tag_outlined, "Level", "Year ${profile['year_of_study']} • Sem ${profile['current_semester']}"),
                        ]),

                        const SizedBox(height: 32),
                        _sectionTitle("Contact Options"),
                        const SizedBox(height: 12),
                        _buildContactBar(profile['phone_number'], profile['email']),
                        
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> profile, bool isSupervised, bool marksAwarded) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      decoration: BoxDecoration(
        color: Colors.blue.shade800,
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          CircleAvatar(
            radius: 45,
            backgroundColor: Colors.white24,
            child: Text(profile['full_name']?[0] ?? "S", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          const SizedBox(height: 16),
          Text(profile['full_name'] ?? "Unknown Student", style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          Text(profile['reg_number'] ?? "---", style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(isSupervised ? "SUPERVISED" : "PENDING VISIT", isSupervised ? Colors.green : Colors.amber),
              const SizedBox(width: 8),
              _statusBadge(marksAwarded ? "GRADED" : "NOT GRADED", marksAwarded ? Colors.purple : Colors.grey),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.5))),
      child: Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue.shade900));
  }

  Widget _actionCard(IconData icon, String label, Color color, bool completed, VoidCallback onTap) {
    return InkWell(
      onTap: completed ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: completed ? color.withOpacity(0.2) : Colors.grey.shade200),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Icon(completed ? Icons.check_circle : icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: completed ? color : Colors.blueGrey)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: children),
    );
  }

  Widget _infoRow(IconData icon, String label, dynamic value) {
    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 18, color: Colors.grey),
      title: Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
      subtitle: Text(value?.toString() ?? "---", style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildContactBar(String? phone, String? email) {
    return Row(
      children: [
        _contactButton(Icons.phone_outlined, Colors.green, () => _launchURL("tel:$phone")),
        const SizedBox(width: 12),
        _contactButton(Icons.email_outlined, Colors.blue, () => _launchURL("mailto:$email")),
        const SizedBox(width: 12),
        _contactButton(Icons.chat_outlined, Colors.teal, () => _launchURL("sms:$phone")),
      ],
    );
  }

  Widget _contactButton(IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(15), border: Border.all(color: color.withOpacity(0.2))),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
