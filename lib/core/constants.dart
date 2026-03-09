import 'package:flutter/material.dart';


class AppColors {
  // Supabase Signature Palette
  static const Color supabaseGreen = Color(0xFF3ECF8E);
  static const Color supabaseDark = Color(0xFF1C1C1C); // Backgrounds
  static const Color supabaseBlack = Color(0xFF121212); // Deep backgrounds
  static const Color supabaseGrey = Color(0xFF2E2E2E); // Cards/Inputs
  static const Color supabaseText = Color(0xFFEDEDED); // Clean white text
}

class AppConstants {
  // Supabase Credentials
  static const String supabaseUrl = 'https://yxnuvrlbugrxtqcdjrhk.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inl4bnV2cmxidWdyeHRxY2RqcmhrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIxNTE0OTAsImV4cCI6MjA4NzcyNzQ5MH0.0kN8weVPlgYCU7DxwhT-h0fPgCBfHKizvI1LxjnHTyw';

  // Role Logic Labels
  static const String roleSystemAdmin = 'system_admin';
  static const String roleDeptHead = 'dept_head';
  static const String roleTeacher = 'teacher';

  // Attendance Geofencing Constants (For future phase)
  static const double schoolLat = 5.9234; // Example Coordinate
  static const double schoolLng = -0.1234;
  static const double acceptanceRadiusMeters = 50.0;

  // Departments
  static const List<String> departments = [
    'KG',
    'Primary',
    'JHS',
    'Administration'
  ];

}

// Global Enum for clean code logic
enum UserRole { systemAdmin, deptHead, teacher }