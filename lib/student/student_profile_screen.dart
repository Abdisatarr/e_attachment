import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class StudentProfileScreen extends StatefulWidget {
  final Profile profile;

  const StudentProfileScreen({super.key, required this.profile});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _phoneController;
  final _phoneFocus = FocusNode();

  bool _loading = true;
  bool _saving = false;

  late Profile _profile;

  Map<String, dynamic>? _industrialDetails;
  Map<String, dynamic>? _academicAttachment;
  Map<String, dynamic>? _semester;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _phoneController = TextEditingController(text: widget.profile.phoneNumber);
    _loadData();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<Profile> _fetchProfile() async {
    final uid = widget.profile.id;
    final data = await supabase
        .from('profiles')
        .select('''
        id,
        full_name,
        email,
        role,
        status,
        created_at,
        reg_number,
        phone_number,
        school_id,
        department_id,
        program_id,
        year_of_study,
        current_semester,
        schools(name),
        departments(name),
        programs(name)
      ''')
        .eq('id', uid)
        .maybeSingle();

    if (data == null) throw Exception("Profile not found");
    return Profile.fromMap(Map<String, dynamic>.from(data));
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final freshProfile = await _fetchProfile();
      final semester = await supabase
          .from('attachment_semesters')
          .select()
          .eq('is_active', true)
          .maybeSingle();

      Map<String, dynamic>? industrial;
      Map<String, dynamic>? academic;

      if (semester != null) {
        industrial = await supabase
            .from('industrial_attachment_details')
            .select()
            .eq('student_id', freshProfile.id)
            .eq('attachment_semester_id', semester['id'])
            .maybeSingle();

        academic = await supabase
            .from('student_attachments')
            .select()
            .eq('student_id', freshProfile.id)
            .eq('attachment_semester_id', semester['id'])
            .maybeSingle();
      }

      if (mounted) {
        setState(() {
          _profile = freshProfile;
          _phoneController.text = freshProfile.phoneNumber;
          _semester = semester;
          _industrialDetails = industrial;
          _academicAttachment = academic;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    _phoneFocus.unfocus();
    setState(() => _saving = true);

    try {
      await supabase.from('profiles').update({
        'phone_number': _phoneController.text.trim(),
      }).eq('id', _profile.id);

      final updated = await _fetchProfile();
      if (mounted) {
        setState(() => _profile = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Phone number updated successfully"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Update failed: $e"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("My Profile", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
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
                            _buildSection(
                              title: "Personal Information",
                              icon: Icons.person_outline,
                              children: [
                                _buildInfoTile("Full Name", _profile.fullName, Icons.badge_outlined),
                                _buildInfoTile("Reg Number", _profile.regNumber, Icons.numbers_outlined),
                                _buildInfoTile("Institutional Email", _profile.email, Icons.email_outlined),
                                const SizedBox(height: 12),
                                _buildEditablePhone(),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: "Academic Details",
                              icon: Icons.school_outlined,
                              children: [
                                _buildInfoTile("School", _profile.schoolName ?? "Not Set", Icons.account_balance_outlined),
                                _buildInfoTile("Department", _profile.departmentName ?? "Not Set", Icons.account_tree_outlined),
                                _buildInfoTile("Program", _profile.programName ?? "Not Set", Icons.menu_book_outlined),
                                Row(
                                  children: [
                                    Expanded(child: _buildInfoTile("Year", "Year ${_profile.yearOfStudy ?? 'N/A'}", Icons.calendar_today_outlined)),
                                    const SizedBox(width: 12),
                                    Expanded(child: _buildInfoTile("Semester", "Sem ${_profile.currentSemester ?? 'N/A'}", Icons.tag_outlined)),
                                  ],
                                ),
                              ],
                            ),
                            if (_industrialDetails != null) ...[
                              const SizedBox(height: 24),
                              _buildSection(
                                title: "Current Attachment",
                                icon: Icons.business_outlined,
                                children: [
                                  _buildInfoTile("Company", _industrialDetails!['company_name'] ?? "N/A", Icons.apartment),
                                  _buildInfoTile("Physical Location", _industrialDetails!['attachment_location'] ?? "N/A", Icons.location_on_outlined),
                                  _buildInfoTile("Industrial Supervisor", _industrialDetails!['industrial_supervisor_name'] ?? "N/A", Icons.person_pin_outlined),
                                  _buildInfoTile("Payment Status", _industrialDetails!['payment_receipt_url'] != null ? "Receipt Uploaded" : "No Receipt", Icons.payments_outlined),
                                ],
                              ),
                            ],
                            const SizedBox(height: 32),
                            SizedBox(
                              width: double.infinity,
                              height: 55,
                              child: ElevatedButton(
                                onPressed: _saving ? null : _saveProfile,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade800,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                  elevation: 0,
                                ),
                                child: _saving
                                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text("Save Phone Number", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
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
            child: Text(_profile.fullName[0], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          const SizedBox(height: 16),
          Text(_profile.fullName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text("Student Account", style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required IconData icon, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Colors.blue.shade800),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon) {
    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 18, color: Colors.grey.shade400),
      title: Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildEditablePhone() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextFormField(
        controller: _phoneController,
        focusNode: _phoneFocus,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(
          labelText: "Phone Number (Editable)",
          prefixIcon: const Icon(Icons.phone_android_outlined, size: 18),
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        validator: (v) => (v == null || v.length < 10) ? "Enter a valid phone number" : null,
      ),
    );
  }
}
