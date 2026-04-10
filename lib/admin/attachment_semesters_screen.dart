import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/admin_service.dart';

class AttachmentSemestersScreen extends StatefulWidget {
  const AttachmentSemestersScreen({super.key});

  @override
  State<AttachmentSemestersScreen> createState() =>
      _AttachmentSemestersScreenState();
}

class _AttachmentSemestersScreenState extends State<AttachmentSemestersScreen> {
  final service = AdminService();

  List<Map<String, dynamic>> semesters = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadSemesters();
  }

  Future<void> loadSemesters() async {
    setState(() => loading = true);
    try {
      final data = await service.getAttachmentSemesters();
      if (mounted) {
        setState(() {
          semesters = data;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> createSemester(DateTime start, DateTime end) async {
    final name = "${DateFormat('MMM yyyy').format(start)} – ${DateFormat('MMM yyyy').format(end)}";
    
    await service.createAttachmentSemester(
      name: name,
      startDate: start,
      endDate: end,
    );

    if (mounted) {
      Navigator.pop(context);
      loadSemesters();
    }
  }

  void openCreateDialog() {
    DateTime? startDate;
    DateTime? endDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("New Attachment Semester", style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dateSelector(
                label: "Start Date",
                selectedDate: startDate,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setStateDialog(() => startDate = picked);
                },
              ),
              const SizedBox(height: 16),
              _dateSelector(
                label: "End Date",
                selectedDate: endDate,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: startDate?.add(const Duration(days: 90)) ?? DateTime.now(),
                    firstDate: startDate ?? DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setStateDialog(() => endDate = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: (startDate == null || endDate == null) 
                ? null 
                : () => createSemester(startDate!, endDate!),
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Text("Save Semester"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateSelector({required String label, required DateTime? selectedDate, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 20, color: Colors.blue),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                Text(
                  selectedDate == null ? "Select Date" : DateFormat('MMMM yyyy').format(selectedDate),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Attachment Semesters", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openCreateDialog,
        backgroundColor: Colors.blue.shade800,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add Semester", style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: Colors.blue.shade800,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Manage Cycles", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text("Define and activate attachment periods for students.", style: TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : semesters.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_note, size: 80, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text("No semesters created yet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                            const Text("Tap the + button to add your first semester.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: semesters.length,
                        itemBuilder: (_, i) {
                          final s = semesters[i];
                          final bool isActive = s['is_active'] ?? false;
                          final start = DateTime.parse(s['start_date'].toString());
                          final end = DateTime.parse(s['end_date'].toString());

                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: isActive ? Colors.blue.shade400 : Colors.grey.shade200, width: isActive ? 2 : 1),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                                    child: Icon(Icons.date_range, color: Colors.blue.shade800),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Text(
                                          "${DateFormat('MMM d, yyyy').format(start)} – ${DateFormat('MMM d, yyyy').format(end)}",
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    children: [
                                      Text(isActive ? "ACTIVE" : "INACTIVE", 
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isActive ? Colors.green : Colors.grey)),
                                      Switch(
                                        value: isActive,
                                        activeColor: Colors.green,
                                        onChanged: (v) async {
                                          if (v) {
                                            await service.setActiveAttachmentSemester(s['id']);
                                          } else {
                                            await service.deactivateAttachmentSemester(s['id']);
                                          }
                                          loadSemesters();
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
