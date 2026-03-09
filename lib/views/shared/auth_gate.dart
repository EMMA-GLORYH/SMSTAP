import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/profile_model.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import '../auth/account_pending_screen.dart';
import '../system_admin/admin_dashboard.dart';
import '../teacher/teacher_dashboard.dart';
import '../dept_head/dept_head_dashboard.dart';
import '../../widgets/status_widgets.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // FAST PATH: Immediate redirect if session is gone
        final session = snapshot.data?.session;
        if (session == null) {
          return const LoginScreen();
        }

        // Only proceed to FutureBuilder if we have a valid session
        return FutureBuilder<ProfileModel?>(
          // Use a key to ensure the FutureBuilder resets correctly on new sessions
          key: ValueKey(session.user.id),
          future: authService.getCurrentProfile(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: Color(0xFF121212),
                body: AppLoadingOverlay(message: "VERIFYING IDENTITY..."),
              );
            }

            if (profileSnapshot.hasError || !profileSnapshot.hasData) {
              // Using microtask to prevent calling signOut during build
              Future.microtask(() => authService.signOut());
              return const LoginScreen();
            }

            final profile = profileSnapshot.data!;

            // Activation Check
            if (!profile.isActive && !profile.isSystemAdmin) {
              return const AccountPendingScreen();
            }

            // Role-Based Routing
            if (profile.isSystemAdmin) {
              return const AdminDashboard();
            } else if (profile.isDeptHead) {
              return const DeptHeadDashboard();
            } else {
              return const TeacherDashboard();
            }
          },
        );
      },
    );
  }
}