// lib/services/auth_service.dart
// Centralized authentication + profile management for Supabase.

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class AuthService {
  AuthService._internal();
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  final SupabaseClient _client = Supabase.instance.client;

  // ---------------------------------------------------------------------------
  // SIGN UP (Students only)
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    required String regNumber,
    required String schoolId,
    required String departmentId,
    required String programId,
    required int yearOfStudy,
    required int currentSemester,
    String phoneNumber = "",
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
      );

      final user = res.user;
      if (user == null) {
        throw Exception('Signup failed: no user returned from Supabase.');
      }

      final profileMap = {
        'id': user.id,
        'full_name': fullName,
        'email': email,
        'role': role,
        'status': 'active',
        'phone_number': phoneNumber,
        'reg_number': regNumber,
        'school_id': schoolId,
        'department_id': departmentId,
        'program_id': programId,
        'year_of_study': yearOfStudy,
        'current_semester': currentSemester,
      };

      final inserted = await _client
          .from('profiles')
          .insert(profileMap)
          .select()
          .single();

      return {
        "profile": Profile.fromMap(inserted),
        "userId": user.id,
      };
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Signup failed. ${e.toString()}');
    }
  }

  // ---------------------------------------------------------------------------
  // LOGIN — Loads full academic identity
  // ---------------------------------------------------------------------------
  Future<Profile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = res.user;
      if (user == null) {
        throw Exception('Invalid email or password.');
      }

      final profileMap = await _client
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
          .eq('id', user.id)
          .maybeSingle();

      if (profileMap == null) {
        throw Exception("Profile not found.");
      }

      final profile = Profile.fromMap(profileMap);

      if (profile.role == "supervisor" && profile.status != "active") {
        throw Exception(
          "Your account is not activated. Please use your invitation link or contact admin.",
        );
      }

      return profile;
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Login failed. ${e.toString()}');
    }
  }

  // ---------------------------------------------------------------------------
  // GET CURRENT PROFILE
  // ---------------------------------------------------------------------------
  Future<Profile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final profileMap = await _client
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
            current_semester
          ''')
          .eq('id', user.id)
          .single();

      return Profile.fromMap(profileMap);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // SUPERVISOR ACTIVATION (NEW — via Edge Functions)
  // ---------------------------------------------------------------------------

  Future<bool> isActivationTokenValid(String token) async {
    final response = await _client.functions.invoke(
      'validate_activation_token',
      body: {'token': token},
    );

    return response.data['valid'] == true;
  }

  Future<void> activateSupervisor({
    required String token,
    required String password,
  }) async {
    final response = await _client.functions.invoke(
      'activate_supervisor',
      body: {'token': token, 'password': password},
    );

    if (response.status != 200) {
      throw Exception(response.data['error'] ?? "Activation failed");
    }
  }

  Future<void> markInvitationUsed(String token) async {
    await _client.functions.invoke(
      'mark_invitation_used',
      body: {'token': token},
    );
  }

  // ---------------------------------------------------------------------------
  // UPDATE PASSWORD
  // ---------------------------------------------------------------------------
  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  // ---------------------------------------------------------------------------
  // LOGOUT
  // ---------------------------------------------------------------------------
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
