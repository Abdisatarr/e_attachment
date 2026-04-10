import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../widgets/full_screen_image_viewer.dart';

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  final _adminService = AdminService();

  List<Map<String, dynamic>> _rows = [];
  List<Map<String, dynamic>> _filtered = [];

  bool _loading = true;
  bool _error = false;
  bool _actionLoading = false;

  String _search = "";
  String _filter = "all"; // all, pending, approved, rejected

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
      final data = await _adminService.getRegisteredStudents();
      if (mounted) {
        setState(() {
          _rows = data;
          _applyFilters();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    List<Map<String, dynamic>> temp = [..._rows];

    // Search filter
    if (_search.isNotEmpty) {
      temp = temp.where((row) {
        final profile = row['profiles'] ?? {};
        final name = (profile['full_name'] ?? "").toString().toLowerCase();
        final reg = (profile['reg_number'] ?? "").toString().toLowerCase();
        return name.contains(_search) || reg.contains(_search);
      }).toList();
    }

    // Status filter
    if (_filter != "all") {
      temp = temp.where((row) {
        final status = row['payment_status'] ?? "pending";
        return status == _filter;
      }).toList();
    }

    setState(() => _filtered = temp);
  }

  Future<void> _handleVerification(String studentId, bool approve) async {
    final action = approve ? "Approve" : "Reject";
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("$action Payment"),
        content: Text("Are you sure you want to $action this payment submission?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? Colors.green : Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    setState(() => _actionLoading = true);

    try {
      await _adminService.verifyPayment(studentId, approve);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: approve ? Colors.green : Colors.red,
            content: Text(approve ? "Payment approved successfully." : "Payment rejected."),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Action failed. Please try again.")),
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
        title: const Text("Payment Verification", 
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // HEADER & FILTERS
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
                const SizedBox(height: 8),
                TextField(
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: "Search student or reg number...",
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
                    _search = v.toLowerCase();
                    _applyFilters();
                  },
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip("all", "All Submissions", Icons.list),
                      _filterChip("pending", "Pending", Icons.hourglass_empty),
                      _filterChip("approved", "Approved", Icons.check_circle_outline),
                      _filterChip("rejected", "Rejected", Icons.cancel_outlined),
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
                      : _filtered.isEmpty
                          ? _buildEmptyView()
                          : _buildListView(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label, IconData icon) {
    final isSelected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.blue.shade800),
        selected: isSelected,
        onSelected: (v) {
          setState(() {
            _filter = key;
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

  Widget _buildListView() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _filtered.length,
      itemBuilder: (context, index) {
        final row = _filtered[index];
        final profile = row['profiles'] ?? {};
        final status = row['payment_status'] ?? "pending";
        final receiptUrl = row['payment_receipt_url'];

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.blue.shade50,
                          radius: 24,
                          child: Text(profile['full_name']?[0] ?? "S", 
                            style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile['full_name'] ?? "Unknown", 
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text(profile['reg_number'] ?? "---", 
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                            ],
                          ),
                        ),
                        _statusBadge(status),
                      ],
                    ),
                    const Divider(height: 24),
                    _detailRow(Icons.school_outlined, "School", profile['school']?['name']),
                    _detailRow(Icons.business_outlined, "Dept", profile['department']?['name']),
                    _detailRow(Icons.menu_book_outlined, "Prog", profile['program']?['name']),
                    _detailRow(Icons.calendar_today_outlined, "Level", "Year ${profile['year_of_study']} - Sem ${profile['current_semester']}"),
                    const SizedBox(height: 16),
                    
                    const Text("PAYMENT RECEIPT", 
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
                    const SizedBox(height: 8),
                    receiptUrl == null
                      ? Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                          child: const Row(children: [Icon(Icons.warning_amber, size: 16, color: Colors.orange), SizedBox(width: 8), Text("No receipt uploaded", style: TextStyle(fontSize: 12))]),
                        )
                      : GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullScreenImageViewer(imageUrl: receiptUrl))),
                          child: Container(
                            height: 100,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              image: DecorationImage(image: NetworkImage(receiptUrl), fit: BoxFit.cover),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black54, Colors.transparent]),
                              ),
                              alignment: Alignment.bottomRight,
                              padding: const EdgeInsets.all(8),
                              child: const Icon(Icons.fullscreen, color: Colors.white, size: 20),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              if (status == "pending" && !_actionLoading)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _handleVerification(profile['id'], false),
                          icon: const Icon(Icons.close, color: Colors.red),
                          label: const Text("Reject", style: TextStyle(color: Colors.red)),
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                        ),
                      ),
                      Container(width: 1, height: 30, color: Colors.grey.shade300),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _handleVerification(profile['id'], true),
                          icon: const Icon(Icons.check, color: Colors.green),
                          label: const Text("Approve", style: TextStyle(color: Colors.green)),
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusBadge(String status) {
    Color color = Colors.orange;
    if (status == "approved") color = Colors.green;
    if (status == "rejected") color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 8),
          Text("$label: ", style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Expanded(child: Text(value ?? "N/A", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const SizedBox(height: 16),
          const Text("Could not load payment data", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          TextButton(onPressed: _load, child: const Text("Retry")),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("No records found", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
          const Text("Students haven't submitted receipts for this semester.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
