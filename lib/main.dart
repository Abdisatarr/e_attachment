// lib/main.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'package:app_links/app_links.dart';

import 'splash_screen.dart';

// AUTH SCREENS
import 'auth/login_screen.dart';
import 'auth/activate_supervisor_screen.dart';
import 'package:e_attachment/auth/reset_password_screen.dart';

// CORE
import 'core/role_router.dart';

// MODELS
import 'models/profile.dart';

// SERVICES
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://ebfepzozxnrvmxieyysx.supabase.co',
    anonKey:
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImViZmVwem96eG5ydm14aWV5eXN4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAyMDY3MjcsImV4cCI6MjA4NTc4MjcyN30.U_Hw9eZFoFrD1pEyjzRfe9l3O9y3vmoBMbvLb8B5CpE',
  );

  // Wait for Supabase to restore session
  await Supabase.instance.client.auth.onAuthStateChange.first;

  runApp(const AttachmentApp());
}

class AttachmentApp extends StatelessWidget {
  const AttachmentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'e-Attachment',
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),

      // -------------------------------------------------------
      // DEEP LINK HANDLING (Supervisor Activation)
      // -------------------------------------------------------
      onGenerateRoute: (settings) {
        if (settings.name != null &&
            settings.name!.startsWith('/activate')) {
          final uri = Uri.parse(settings.name!);
          final token = uri.queryParameters['token'] ?? '';

          return MaterialPageRoute(
            builder: (_) => ActivateSupervisorScreen(token: token),
          );
        }
        return null;
      },

      // -------------------------------------------------------
      // GLOBAL THEME
      // -------------------------------------------------------
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),

        appBarTheme: AppBarTheme(
          backgroundColor: Colors.blue.shade700,
          foregroundColor: Colors.white,
          elevation: 0,
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        cardTheme: CardThemeData(
          elevation: 3,
          shadowColor: Colors.black12,
          surfaceTintColor: Colors.white,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        textTheme: TextTheme(
          titleMedium: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade900,
          ),
        ),
      ),
    );
  }
}

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  final _auth = AuthService();
  Future<Profile?>? _future;

  StreamSubscription<Uri>? _linkSub;
  late final AppLinks _appLinks;

  @override
  void initState() {
    super.initState();
    _future = _auth.getCurrentProfile();
    _initDeepLinks();
  }

  // -------------------------------------------------------
  // DEEP LINK HANDLER (app_links)
  // -------------------------------------------------------
  void _initDeepLinks() async {
    _appLinks = AppLinks();

    // App launched from a deep link
    final Uri? initial = await _appLinks.getInitialLink();
    if (initial != null) _handleUri(initial);

    // App already running → listen for new links
    _linkSub = _appLinks.uriLinkStream.listen(
          (Uri uri) => _handleUri(uri),
      onError: (err) {},
    );
  }

  void _handleUri(Uri uri) {
    // Supervisor activation
    if (uri.scheme == 'eattachment' && uri.host == 'activate') {
      final token = uri.queryParameters['token'];
      if (token != null && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ActivateSupervisorScreen(token: token),
          ),
        );
      }
      return;
    }

    // Password reset
    if (uri.scheme == 'eattachment' && uri.host == 'reset') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const ResetPasswordScreen(),
        ),
      );
      return;
    }
  }


  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  // -------------------------------------------------------
  // EXISTING LOGIC (unchanged)
  // -------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Profile?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return RoleRouter(profile: snapshot.data!);
        }

        return const LoginScreen();
      },
    );
  }
}
