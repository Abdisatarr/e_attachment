// lib/core/role_router.dart

import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../student/student_dashboard.dart';
import '../admin/admin_dashboard.dart';
import '../supervisor/supervisor_dashboard.dart';

class RoleRouter extends StatelessWidget {
  final Profile profile;
  const RoleRouter({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    switch (profile.role) {
      case 'student':
        return StudentDashboard(profile: profile);

      case 'supervisor':
        return SupervisorDashboard(profile: profile);

      case 'admin':
        return AdminDashboard(profile: profile);

      default:
        return Scaffold(
          body: Center(
            child: Text(
              'Unknown role: ${profile.role}',
              style: const TextStyle(fontSize: 18, color: Colors.red),
            ),
          ),
        );
    }
  }
}
