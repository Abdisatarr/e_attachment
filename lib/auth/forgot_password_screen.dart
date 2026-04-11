import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _loading = false;
  String? _message;
  bool _isError = false;
  bool _cooldownActive = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startShortCooldown() {
    setState(() => _cooldownActive = true);
    Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _cooldownActive = false);
    });
  }

  Future<void> _sendReset() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailCtrl.text.trim();
    
    setState(() {
      _loading = true;
      _message = null;
      _isError = false;
    });

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        email,
        redirectTo: "eattachment://reset",
      );

      if (mounted) {
        setState(() {
          _isError = false;
          _message = "Success! A reset link has been sent to your institutional email.";
        });
        
        // Return to login after 3 seconds
        Timer(const Duration(seconds: 3), () {
          if (mounted) Navigator.pop(context);
        });
      }
    } catch (e) {
      if (mounted) {
        final errorStr = e.toString().toLowerCase();
        setState(() {
          _isError = true;
          if (errorStr.contains("over_email_send_rate_limit")) {
            _message = "Too many attempts. Please wait a few minutes and try again.";
            _startShortCooldown();
          } else {
            _message = "Failed to send reset link. Please check your connection.";
          }
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text("Reset Password", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // HEADER SECTION
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                      ],
                    ),
                    child: Icon(Icons.lock_reset_outlined, size: 64, color: Colors.blue.shade800),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    "Forgot Password?",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xff1e293b)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Enter your university email and we'll send you instructions to reset your password.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xff64748b), height: 1.5),
                  ),
                  const SizedBox(height: 32),

                  // FEEDBACK MESSAGE
                  if (_message != null)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: _isError ? Colors.red.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _isError ? Colors.red.shade100 : Colors.green.shade100),
                      ),
                      child: Row(
                        children: [
                          Icon(_isError ? Icons.error_outline : Icons.check_circle_outline, 
                            color: _isError ? Colors.red.shade700 : Colors.green.shade700, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _message!,
                              style: TextStyle(
                                color: _isError ? Colors.red.shade700 : Colors.green.shade700,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // FORM
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: "Email Address",
                            hintText: "e.g. bscs/2023/123@university.com",
                            prefixIcon: const Icon(Icons.email_outlined),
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
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return "Email is required";
                            if (!v.contains("@")) return "Enter a valid email address";
                            return null;
                          },
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton(
                            onPressed: (_loading || _cooldownActive) ? null : _sendReset,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade800,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: _loading
                                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text(_cooldownActive ? "Please wait..." : "Send Reset Instructions", 
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Back to Login",
                      style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
