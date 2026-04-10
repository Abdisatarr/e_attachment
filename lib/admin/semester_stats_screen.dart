import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/attachment_semester_service.dart';
import '../../services/admin_service.dart';

class SemesterStatsScreen extends StatefulWidget {
  const SemesterStatsScreen({super.key});

  @override
  State<SemesterStatsScreen> createState() => _SemesterStatsScreenState();
}

class _SemesterStatsScreenState extends State<SemesterStatsScreen> {
  final _semesterService = AttachmentSemesterService();
  final _adminService = AdminService();

  Map<String, dynamic>? _semester;
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _departmentValidity = [];

  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final sem = await _semesterService.getActiveSemester();

      if (sem != null) {
        final stats = await _adminService.getSemesterStats(sem['id']);
        final deptValidity = await _adminService.getDepartmentValidityForSemester(sem['id']);

        if (mounted) {
          setState(() {
            _semester = sem;
            _stats = stats;
            _departmentValidity = deptValidity;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _semester = null;
            _stats = null;
            _departmentValidity = [];
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _statCard({
    required String title,
    required int value,
    required int total,
    required IconData icon,
    required Color color,
  }) {
    final double percentage = (total > 0) ? (value / total) : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                "${(percentage * 100).toInt()}%",
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value.toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            borderRadius: BorderRadius.circular(10),
            minHeight: 4,
          ),
        ],
      ),
    );
  }

  String _formatDate(String? iso) {
    if (iso == null) return "N/A";
    try {
      final d = DateTime.parse(iso);
      return DateFormat('MMM d, yyyy').format(d);
    } catch (e) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Semester Analytics", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        elevation: 0,
        backgroundColor: Colors.blue.shade800,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error
                ? _buildErrorState()
                : _semester == null
                    ? _buildNoSemesterState()
                    : _buildDashboard(),
      ),
    );
  }

  Widget _buildDashboard() {
    final stats = _stats!;
    final int baseCount = stats['eligible'] > 0 ? stats['eligible'] : 1;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER SECTION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade800, Colors.blue.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text("CURRENT ACTIVE CYCLE", 
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _semester!['name'],
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.white70, size: 14),
                        const SizedBox(width: 8),
                        Text(
                          "${_formatDate(_semester!['start_date'])} – ${_formatDate(_semester!['end_date'])}",
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Text("Key Performance Indicators", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),

        // STATS GRID
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
            ),
            delegate: SliverChildListDelegate([
              _statCard(
                title: "Eligible Students",
                value: stats['eligible'],
                total: stats['eligible'],
                icon: Icons.group_outlined,
                color: Colors.blue,
              ),
              _statCard(
                title: "Registered",
                value: stats['registered'],
                total: baseCount,
                icon: Icons.how_to_reg_outlined,
                color: Colors.indigo,
              ),
              _statCard(
                title: "Payments Verified",
                value: stats['paid'],
                total: stats['registered'] > 0 ? stats['registered'] : 1,
                icon: Icons.payments_outlined,
                color: Colors.green,
              ),
              _statCard(
                title: "Supervised",
                value: stats['supervised'],
                total: baseCount,
                icon: Icons.verified_user_outlined,
                color: Colors.purple,
              ),
              _statCard(
                title: "Marks Recorded",
                value: stats['rewarded'],
                total: baseCount,
                icon: Icons.analytics_outlined,
                color: Colors.teal,
              ),
            ]),
          ),
        ),

        // DEPARTMENT VALIDITY
        if (_departmentValidity.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 32, 20, 16),
              child: Text("Department Readiness", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final dept = _departmentValidity[index];
                  final bool isValid = dept['is_valid'] == true;
                  final int registered = dept['registered'] ?? 0;
                  final int minReq = dept['minimum_required'] ?? 0;
                  final double progress = (minReq > 0) ? (registered / minReq).clamp(0.0, 1.0) : 0.0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isValid ? Icons.check_circle : Icons.error_outline,
                              color: isValid ? Colors.green : Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                dept['department_name'] ?? 'Unknown department',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (isValid ? Colors.green : Colors.amber).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isValid ? "READY" : "PENDING",
                                style: TextStyle(
                                  fontSize: 10, 
                                  fontWeight: FontWeight.bold, 
                                  color: isValid ? Colors.green.shade700 : Colors.amber.shade900
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Quorum Progress", style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            Text("$registered / $minReq students", 
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade100,
                            valueColor: AlwaysStoppedAnimation<Color>(isValid ? Colors.green : Colors.amber),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                childCount: _departmentValidity.length,
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 80, color: Colors.red.shade200),
          const SizedBox(height: 16),
          const Text("Connection Issue", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text("We couldn't load the statistics right now.", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            label: const Text("Try Again"),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSemesterState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.insert_chart_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text("No Active Semester", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            const Text(
              "Analytics are only available for the currently active attachment cycle. Please activate one in the 'Attachment Semesters' screen.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
