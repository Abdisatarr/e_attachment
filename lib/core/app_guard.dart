import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/profile.dart';
import '../auth/login_screen.dart';
import 'role_router.dart';

class AppGuard extends StatefulWidget {
  const AppGuard({super.key});

  @override
  State<AppGuard> createState() => _AppGuardState();
}

class _AppGuardState extends State<AppGuard> {
  final _auth = AuthService();
  bool _loading = true;
  Profile? _profile;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    try {
      final profile = await _auth.getCurrentProfile();

      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (_) {
      // If anything goes wrong, force login
      setState(() {
        _profile = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Show loading screen while checking session
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // 2. If no session or no profile → go to login
    if (_profile == null) {
      return const LoginScreen();
    }

    // 3. Valid session → route based on role
    return RoleRouter(profile: _profile!);
  }
}
