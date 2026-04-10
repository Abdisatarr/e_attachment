import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../models/profile.dart';
import '../services/eligibility_service.dart';

class AttachmentDetailsScreen extends StatefulWidget {
  final Profile profile;

  const AttachmentDetailsScreen({super.key, required this.profile});

  @override
  State<AttachmentDetailsScreen> createState() =>
      _AttachmentDetailsScreenState();
}

class _AttachmentDetailsScreenState extends State<AttachmentDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _companyController = TextEditingController();
  final _locationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _industrialNameController = TextEditingController();
  final _industrialEmailController = TextEditingController();
  final _industrialPhoneController = TextEditingController();

  DateTime? _startDate;
  DateTime? _endDate;
  bool _loading = false;

  @override
  void dispose() {
    _companyController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _industrialNameController.dispose();
    _industrialEmailController.dispose();
    _industrialPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startDate ?? now) : (_endDate ?? (_startDate?.add(const Duration(days: 90)) ?? now)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue.shade800,
              onPrimary: Colors.white,
              onSurface: Colors.blue.shade900,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        // If end date is before new start date, reset it or push it forward
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = _startDate!.add(const Duration(days: 90));
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select both start and end dates"), behavior: SnackBarBehavior.floating),
      );
      return;
    }

    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("End date cannot be before start date"), behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final regNumber = widget.profile.regNumber;

      // 1. Eligibility check
      final eligibility = await EligibilityService().checkEligibility(regNumber);

      if (!eligibility["ok"]) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(eligibility["message"]),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        setState(() => _loading = false);
        return;
      }

      // 2. Get active attachment semester
      final activeSemester = await Supabase.instance.client
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      if (activeSemester == null) {
        throw Exception("No active attachment semester found.");
      }

      final semesterId = activeSemester['id'];
      final uid = Supabase.instance.client.auth.currentUser!.id;

      // 3. Insert industrial attachment details
      await Supabase.instance.client
          .from('industrial_attachment_details')
          .insert({
        'student_id': uid,
        'attachment_semester_id': semesterId,
        'company_name': _companyController.text.trim(),
        'attachment_location': _locationController.text.trim(),
        'industrial_supervisor_name': _industrialNameController.text.trim(),
        'industrial_supervisor_phone': _industrialPhoneController.text.trim(),
        'industrial_supervisor_email': _industrialEmailController.text.trim(),
        'start_date': _startDate!.toIso8601String(),
        'end_date': _endDate!.toIso8601String(),
      });

      // 4. Create academic attachment record if not exists
      final existingAcademic = await Supabase.instance.client
          .from('student_attachments')
          .select()
          .eq('student_id', uid)
          .eq('attachment_semester_id', semesterId)
          .maybeSingle();

      if (existingAcademic == null) {
        await Supabase.instance.client.from('student_attachments').insert({
          'student_id': uid,
          'attachment_semester_id': semesterId,
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Attachment registered successfully!"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue.shade800,
        title: const Text(
          "Attachment Registration",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle("Company Information", Icons.business),
                    const SizedBox(height: 12),
                    _buildInput(_companyController, "Company Name", Icons.apartment, "e.g. Google Kenya"),
                    _buildInput(_locationController, "Physical Location", Icons.location_on_outlined, "e.g. Westlands, Nairobi"),
                    _buildInput(_phoneController, "Company Phone Number", Icons.phone_android, "e.g. 0712345678"),
                    
                    const SizedBox(height: 24),
                    _buildSectionTitle("Industrial Supervisor", Icons.person_pin_outlined),
                    const SizedBox(height: 12),
                    _buildInput(_industrialNameController, "Supervisor Full Name", Icons.person_outline, "e.g. John Doe"),
                    _buildInput(_industrialEmailController, "Supervisor Email", Icons.email_outlined, "e.g. supervisor@company.com", keyboardType: TextInputType.emailAddress),
                    _buildInput(_industrialPhoneController, "Supervisor Phone", Icons.phone_outlined, "e.g. 0700111222"),

                    const SizedBox(height: 24),
                    _buildSectionTitle("Duration", Icons.calendar_month_outlined),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDatePicker(
                            label: "Start Date",
                            date: _startDate,
                            onTap: () => _pickDate(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDatePicker(
                            label: "End Date",
                            date: _endDate,
                            onTap: () => _pickDate(isStart: false),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade800,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 0,
                        ),
                        child: _loading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text(
                                "Submit Registration",
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      decoration: BoxDecoration(
        color: Colors.blue.shade800,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Final Step",
            style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 4),
          Text(
            "Placement Details",
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12),
          Text(
            "Please provide accurate details about where you will be undertaking your industrial attachment.",
            style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blue.shade800),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade900,
          ),
        ),
      ],
    );
  }

  Widget _buildInput(TextEditingController controller, String label, IconData icon, String hint, {TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade600),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.blue.shade800, width: 2),
          ),
          labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 14),
          floatingLabelStyle: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold),
        ),
        validator: (v) => v == null || v.isEmpty ? "This field is required" : null,
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.blue.shade800),
                const SizedBox(width: 8),
                Text(
                  date == null ? "Select Date" : DateFormat('dd MMM yyyy').format(date),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: date == null ? Colors.grey.shade400 : Colors.black87,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
