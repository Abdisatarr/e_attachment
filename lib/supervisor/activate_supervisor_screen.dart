import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ActivateSupervisorScreen extends StatefulWidget {
  final String token;

  const ActivateSupervisorScreen({super.key, required this.token});

  @override
  State<ActivateSupervisorScreen> createState() =>
      _ActivateSupervisorScreenState();
}

class _ActivateSupervisorScreenState extends State<ActivateSupervisorScreen> {
  final supabase = Supabase.instance.client;

  bool _loading = true;
  bool _actionLoading = false;
  bool _valid = false;
  String? _reason;
  String? _email;
  
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  
  final _passFocus = FocusNode();
  final _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _validateToken();
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _passFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _validateToken() async {
    try {
      final result = await supabase.rpc(
        'is_activation_token_valid',
        params: {'token': widget.token},
      );

      if (mounted) {
        if (result == null || result['valid'] == false) {
          setState(() {
            _loading = false;
            _valid = false;
            _reason = result?['reason'] ?? 'invalid';
          });
          return;
        }

        setState(() {
          _loading = false;
          _valid = true;
          _email = result['email'];
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _valid = false;
          _reason = 'server_error';
        });
      }
    }
  }

  Future<void> _activate() async {
    if (!_formKey.currentState!.validate()) return;
    _confirmFocus.unfocus();

    setState(() => _actionLoading = true);

    try {
      // 1) Activate supervisor
      final result = await supabase.rpc(
        'activate_supervisor',
        params: {
          'token': widget.token,
          'password': _passwordCtrl.text.trim(),
        },
      );

      if (result == null || result['success'] != true) {
        throw Exception("Activation process failed on server.");
      }

      // 2) Mark invitation as used
      await supabase.rpc(
        'mark_invitation_used',
        params: {'token': widget.token},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account activated successfully! You can now log in."),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // 3) Redirect to login
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
    } catch (e) {
      if (mounted) {
        setState(() => _actionLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Activation failed: ${e.toString()}"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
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
        borderSide: const BorderSide(color: Colors.blue, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Account Activation", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_valid
              ? _buildInvalidView()
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildWelcomeHeader(),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: _buildActivationForm(),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      decoration: BoxDecoration(
        color: Colors.blue.shade800,
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          const Icon(Icons.verified_user_outlined, size: 64, color: Colors.white),
          const SizedBox(height: 16),
          const Text(
            "Finalize Activation",
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "Welcome, $_email",
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInvalidView() {
    String title = "Invalid link";
    String message = "This activation link is invalid or corrupted.";
    IconData icon = Icons.link_off;

    if (_reason == 'expired') {
      title = "Link Expired";
      message = "This activation link has expired. Invitations are valid for 24 hours.";
      icon = Icons.timer_off_outlined;
    } else if (_reason == 'used') {
      title = "Link Already Used";
      message = "This account has already been activated using this link.";
      icon = Icons.check_circle_outline;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 80, color: Colors.red.shade300),
            const SizedBox(height: 24),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
                child: const Text("Back to Login", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivationForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Security Settings", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          const SizedBox(height: 16),
          const Text(
            "Create a new password to secure your supervisor account. Your password must be at least 6 characters long.",
            style: TextStyle(fontSize: 13, color: Colors.blueGrey),
          ),
          const SizedBox(height: 24),
          
          TextFormField(
            controller: _passwordCtrl,
            focusNode: _passFocus,
            obscureText: _obscurePass,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_confirmFocus),
            decoration: _inputDecoration("New Password", Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
              ),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return "Password is required";
              if (v.length < 6) return "Min 6 characters required";
              return null;
            },
          ),
          
          const SizedBox(height: 20),
          
          TextFormField(
            controller: _confirmCtrl,
            focusNode: _confirmFocus,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _activate(),
            decoration: _inputDecoration("Confirm Password", Icons.lock_reset_outlined).copyWith(
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) {
              if (v != _passwordCtrl.text.trim()) return "Passwords do not match";
              return null;
            },
          ),
          
          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: _actionLoading ? null : _activate,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade800,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: _actionLoading
                  ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text("Activate Account", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
