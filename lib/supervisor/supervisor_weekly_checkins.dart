import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supervisor_service.dart';

class SupervisorWeeklyCheckInsScreen extends StatefulWidget {
  final String studentId;

  const SupervisorWeeklyCheckInsScreen({
    super.key,
    required this.studentId,
  });

  @override
  State<SupervisorWeeklyCheckInsScreen> createState() =>
      _SupervisorWeeklyCheckInsScreenState();
}

class _SupervisorWeeklyCheckInsScreenState
    extends State<SupervisorWeeklyCheckInsScreen> {
  final _service = SupervisorService();

  List<Map<String, dynamic>> _weeks = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _service.getWeeklyCheckIns(widget.studentId);
      if (mounted) {
        setState(() {
          _weeks = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Failed to load weekly check-ins.";
          _loading = false;
        });
      }
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return "";
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, yyyy • h:mm a').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int completedCount = _weeks.length;
    final double progress = completedCount / 12;

    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Weekly Progress", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildHeader(completedCount, progress),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _load,
                    child: _error != null
                        ? _buildErrorView()
                        : _weeks.isEmpty && !_loading
                            ? _buildEmptyView()
                            : _buildTimeline(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader(int count, double progress) {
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
            "Attachment Timeline",
            style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Student Attendance",
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(
                "${(progress * 100).toInt()}%",
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "$count of 12 weeks verified",
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 12,
      itemBuilder: (context, index) {
        final weekNumber = index + 1;
        final weekData = _weeks.firstWhere(
          (w) => w['week_number'] == weekNumber,
          orElse: () => {},
        );

        final bool checked = weekData.isNotEmpty;
        final String? submissionDate = weekData['submitted_at'];

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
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
                color: (checked ? Colors.green : Colors.grey).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  weekNumber.toString(),
                  style: TextStyle(
                    color: checked ? Colors.green.shade700 : Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            title: Text(
              "Week $weekNumber",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(
                    checked ? Icons.check_circle_outline : Icons.pending_outlined,
                    size: 14,
                    color: checked ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      checked ? "Submitted: ${_formatDate(submissionDate)}" : "No check-in recorded",
                      style: TextStyle(
                        color: checked ? Colors.green.shade700 : Colors.grey.shade500,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            trailing: Icon(
              checked ? Icons.verified : Icons.radio_button_unchecked,
              color: checked ? Colors.green : Colors.grey.shade300,
              size: 24,
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 24),
          const Text(
            "No Submissions Yet",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey),
          ),
          const SizedBox(height: 12),
          const Text(
            "The student hasn't performed any weekly\ncheck-ins for this cycle.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14),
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
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text("Retry"),
          ),
        ],
      ),
    );
  }
}
