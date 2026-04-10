import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../models/profile.dart';

class WeeklyCheckInScreen extends StatefulWidget {
  final Profile profile;

  const WeeklyCheckInScreen({super.key, required this.profile});

  @override
  State<WeeklyCheckInScreen> createState() => _WeeklyCheckInScreenState();
}

class _WeeklyCheckInScreenState extends State<WeeklyCheckInScreen> {
  final supabase = Supabase.instance.client;

  bool _loading = true;
  bool _submitting = false;

  Map<String, dynamic>? _semester;
  Map<String, dynamic>? _studentAttachment;
  List<Map<String, dynamic>> _checkins = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final uid = widget.profile.id;

      final semester = await supabase
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      if (semester == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      final semesterId = semester['id'];

      final studentAttachment = await supabase
          .from('student_attachments')
          .select()
          .eq('student_id', uid)
          .eq('attachment_semester_id', semesterId)
          .maybeSingle();

      final checkins = await supabase
          .from('weekly_checkins')
          .select()
          .eq('student_id', uid)
          .eq('attachment_semester_id', semesterId);

      if (mounted) {
        setState(() {
          _semester = semester;
          _studentAttachment = studentAttachment;
          _checkins = List<Map<String, dynamic>>.from(checkins);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading data: $e"), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  bool _isCheckedIn(int week) {
    return _checkins.any((c) => c['week_number'] == week);
  }

  Future<void> _submitCheckIn(int week) async {
    if (_submitting) return;

    final uid = widget.profile.id;

    if (_studentAttachment == null || _studentAttachment!['supervisor_id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Action Required: A supervisor must be assigned before you can check in."),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_semester == null) return;

    setState(() => _submitting = true);

    try {
      final semesterId = _semester!['id'];

      await supabase.from('weekly_checkins').insert({
        'student_id': uid,
        'attachment_semester_id': semesterId,
        'week_number': week,
        'submitted_at': DateTime.now().toIso8601String(),
      });

      // Notify supervisor
      await supabase.from('notifications').insert({
        'target_user_id': _studentAttachment!['supervisor_id'],
        'message': "${widget.profile.fullName} has completed the check-in for Week $week.",
        'read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Week $week check-in successful!"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to submit check-in: $e"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  int _getCurrentWeek() {
    if (_semester == null) return 1;
    final start = DateTime.parse(_semester!['start_date']);
    final now = DateTime.now();
    final days = now.difference(start).inDays;
    final week = (days ~/ 7) + 1;
    return week.clamp(1, 12);
  }

  String _formatWeekDate(int week) {
    if (_semester == null) return "";
    final start = DateTime.parse(_semester!['start_date']);
    final openDate = start.add(Duration(days: (week - 1) * 7));
    return DateFormat('MMM dd, yyyy').format(openDate);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Weekly Check-In", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: _semester == null ? _buildNoSemesterView() : _buildCheckInList(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader() {
    final int total = 12;
    final int completed = _checkins.length;
    final double percent = (completed / total).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      decoration: BoxDecoration(
        color: Colors.blue.shade800,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Track Your Progress",
            style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Attachment Timeline",
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(
                "${(percent * 100).toInt()}%",
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "$completed of $total weeks completed",
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckInList() {
    final currentWeek = _getCurrentWeek();

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 12,
      itemBuilder: (context, index) {
        final week = index + 1;
        final checked = _isCheckedIn(week);
        final isPast = week < currentWeek;
        final isCurrent = week == currentWeek;
        final isFuture = week > currentWeek;

        Color statusColor = Colors.orange;
        String statusText = "Pending";
        IconData statusIcon = Icons.pending_actions;

        if (checked) {
          statusColor = Colors.green;
          statusText = "Completed";
          statusIcon = Icons.check_circle;
        } else if (isFuture) {
          statusColor = Colors.grey;
          statusText = "Opens on ${_formatWeekDate(week)}";
          statusIcon = Icons.lock_outline;
        } else if (isPast) {
          statusColor = Colors.red;
          statusText = "Missed";
          statusIcon = Icons.error_outline;
        } else if (isCurrent) {
          statusColor = Colors.blue.shade700;
          statusText = "Available Now";
          statusIcon = Icons.play_circle_outline;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrent && !checked ? Colors.blue.shade200 : Colors.grey.shade200,
              width: isCurrent && !checked ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  week.toString(),
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ),
            title: Text(
              "Week $week",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(statusIcon, size: 14, color: statusColor),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            trailing: checked
                ? const Icon(Icons.verified, color: Colors.green, size: 28)
                : isFuture
                    ? const Icon(Icons.lock, color: Colors.grey, size: 20)
                    : isCurrent
                        ? _submitting
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                            : ElevatedButton(
                                onPressed: () => _submitCheckIn(week),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade800,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text("Check In", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              )
                        : const Icon(Icons.close, color: Colors.red, size: 24),
          ),
        );
      },
    );
  }

  Widget _buildNoSemesterView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 24),
            const Text(
              "No Active Semester",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
            const SizedBox(height: 12),
            const Text(
              "Weekly check-ins are only available during an active attachment period.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
