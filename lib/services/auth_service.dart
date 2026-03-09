import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';

class AuthService {
  final _supabase = Supabase.instance.client;

  // Unique ID to identify this specific phone session
  String _generateSessionToken() => Random().nextInt(100000000).toString();

  String _generateStaffId() {
    final year = DateTime.now().year.toString();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = List.generate(4, (index) => chars[Random().nextInt(chars.length)]).join();
    return 'SCH-$year-$random';
  }

  // 1. Sign Up with Dynamic Role Assignment & Bio
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
    required String department,
    required bool wantsToBeDeptHead,
    String? bio, // ADDED: Now defined in the parameter list
  }) async {
    final systemGeneratedId = _generateStaffId();
    final bool isAdmin = department == 'Administration';

    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'staff_id': systemGeneratedId},
    );

    if (response.user != null) {
      await _supabase.from('profiles').insert({
        'id': response.user!.id,
        'staff_id': systemGeneratedId,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'department': department,
        'is_dept_head': wantsToBeDeptHead,
        'is_teacher': !isAdmin,
        'is_active': false,
        'is_system_admin': isAdmin,
        'bio': bio, // ADDED: Now correctly inserting into the table
        'current_session_id': null,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    return response;
  }

  // 2. Sign In with Single Device Logic
  Future<AuthResponse> signIn(String email, String password) async {
    final response = await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user != null) {
      final newToken = _generateSessionToken();

      // Update Database and Local Metadata with new session ID
      await _supabase.from('profiles').update({
        'current_session_id': newToken,
      }).eq('id', response.user!.id);

      await _supabase.auth.updateUser(
        UserAttributes(data: {'local_session_id': newToken}),
      );
    }
    return response;
  }

  // 3. Professional Sign Out (Clears Database Session)
  Future<void> signOut() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase.from('profiles').update({
          'current_session_id': null,
        }).eq('id', user.id);

        await _supabase.auth.updateUser(
          UserAttributes(data: {'local_session_id': null}),
        );
      }
    } catch (e) {
      debugPrint("Cleanup failed: $e");
    } finally {
      await _supabase.auth.signOut();
    }
  }

  Future<ProfileModel?> getCurrentProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    try {
      final data = await _supabase.from('profiles').select().eq('id', user.id).single();
      return ProfileModel.fromMap(data);
    } catch (e) {
      return null;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.supabase.school://reset-callback/',
      );
    } catch (e) {
      throw e.toString();
    }
  }

  User? get currentUser => _supabase.auth.currentUser;
}