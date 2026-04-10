import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/attachment_semester_service.dart';

class ManageAttachmentSemestersScreen extends StatefulWidget {
  const ManageAttachmentSemestersScreen({super.key});

  @override
  State<ManageAttachmentSemestersScreen> createState() =>
      _ManageAttachmentSemestersScreenState();
}

class _ManageAttachmentSemestersScreenState
    extends State<ManageAttachmentSemestersScreen> {
  final _service = AttachmentSemesterService();
  bool _loading = true;
  List<Map<String, dynamic>> _semesters = [];

  @override
  void initState() {
    super.initState();
    _loadSemesters();
  }

  Future<void> _loadSemesters() async {
    setState(() => _loading = true);
    try {
      final data = await _service.getSemesters();
      if (mounted) {
        setState(() {
          _semesters = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return "N/A";
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  void _showSemesterDialog({Map<String, dynamic>? semester}) {
    final nameController = TextEditingController(text: semester?['name'] ?? "");
    DateTime? startDate = semester?['start_date'] != null
        ? DateTime.parse(semester!['start_date'])
        : null;
    DateTime? endDate = semester?['end_date'] != null
        ? DateTime.parse(semester!['end_date'])
        : null;

    showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(semester == null ? "Add Attachment Semester" : "Edit Semester", 
                style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: "Semester Name",
                        hintText: "e.g., Summer 2024",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.label_important_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _datePickerTile(
                      context: context,
                      label: "Start Date",
                      date: startDate,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          initialDate: startDate ?? DateTime.now(),
                        );
                        if (picked != null) setStateDialog(() => startDate = picked);
                      },
                    ),
                    const SizedBox(height: 12),
                    _datePickerTile(
                      context: context,
                      label: "End Date",
                      date: endDate,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          initialDate: endDate ?? DateTime.now(),
                        );
                        if (picked != null) setStateDialog(() => endDate = picked);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty || startDate == null || endDate == null) return;
                    if (semester == null) {
                      await _service.createSemester(name: nameController.text.trim(), startDate: startDate!, endDate: endDate!);
                    } else {
                      await _service.updateSemester(id: semester['id'], name: nameController.text.trim(), startDate: startDate!, endDate: endDate!);
                    }
                    Navigator.pop(context);
                    _loadSemesters();
                  },
                  child: Text(semester == null ? "Create" : "Save Changes"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _datePickerTile({required BuildContext context, required String label, required DateTime? date, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  Text(date == null ? "Not Selected" : DateFormat('dd MMM yyyy').format(date), 
                    style: const TextStyle(fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  Future<void> _activateSemester(String id) async {
    await _service.activateSemester(id);
    _loadSemesters();
  }

  void _confirmDelete(Map<String, dynamic> semester) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Semester"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Text("Are you sure you want to delete '${semester['name']}'? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await _service.deleteSemester(semester['id']);
              Navigator.pop(context);
              _loadSemesters();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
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
        onPressed: () => _showSemesterDialog(),
        backgroundColor: Colors.blue.shade800,
        label: const Text("Add Semester", style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _semesters.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text("No semesters found", style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text("Click the + button to create one", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _semesters.length,
                  itemBuilder: (_, index) {
                    final s = _semesters[index];
                    final isActive = s['is_active'] == true;
                    final List windows = s['registration_windows'] ?? [];

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isActive ? Colors.blue.shade400 : Colors.grey.shade200,
                          width: isActive ? 2 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s['name'],
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                                  ),
                                ),
                                if (isActive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade200)),
                                    child: Text("ACTIVE", style: TextStyle(color: Colors.green.shade800, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("START DATE", style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.calendar_today, size: 14, color: Colors.blue.shade700),
                                          const SizedBox(width: 8),
                                          Text(_formatDate(s['start_date']), style: const TextStyle(fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, height: 30, color: Colors.grey.shade200),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("END DATE", style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.calendar_today, size: 14, color: Colors.orange.shade700),
                                          const SizedBox(width: 8),
                                          Text(_formatDate(s['end_date']), style: const TextStyle(fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 20),
                            const Text("PARTICIPATING UNITS", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                            const SizedBox(height: 8),
                            if (windows.isEmpty)
                               Text("No registration windows defined", style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic))
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: windows.map((w) {
                                  final sch = w['school']?['name'] ?? 'All Schools';
                                  final dep = w['department']?['name'];
                                  final prog = w['program']?['name'];
                                  final year = w['year_of_study'];
                                  final sem = w['semester_number'];

                                  String label = sch;
                                  if (dep != null) label = dep;
                                  if (prog != null) label = prog;
                                  if (year != null) label += " (Y$year S$sem)";

                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.blue.shade100),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(color: Colors.blue.shade800, fontSize: 11, fontWeight: FontWeight.w500),
                                    ),
                                  );
                                }).toList(),
                              ),

                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (!isActive)
                                  ElevatedButton.icon(
                                    onPressed: () => _activateSemester(s['id']),
                                    icon: const Icon(Icons.check_circle_outline, size: 18),
                                    label: const Text("Activate"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue.shade800,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "Edit",
                                      icon: const Icon(Icons.edit_outlined, color: Colors.orange),
                                      onPressed: () => _showSemesterDialog(semester: s),
                                    ),
                                    IconButton(
                                      tooltip: "Delete",
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () => _confirmDelete(s),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
