// lib/views/auth/account_pending_screen.dart
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';
import '../../models/profile_model.dart';

class AccountPendingScreen extends StatelessWidget {
  const AccountPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<ProfileModel?>(
        future: AuthService().getCurrentProfile(),
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final staffId = profile?.staffId ?? "Generating...";

          return Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_user_outlined,
                    size: 100, color: AppColors.supabaseGreen),
                const SizedBox(height: 30),
                const Text(
                  "Account Pending Verification",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Your registration has been submitted. Please provide the ID below to the Main School Admin for activation.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 40),

                // Branded ID Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.supabaseGrey,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Text("OFFICIAL STAFF ID",
                          style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppColors.supabaseGreen)),
                      const SizedBox(height: 8),
                      SelectableText(
                        staffId,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 1),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Refresh Button (Checks if Admin has verified them yet)
                OutlinedButton.icon(
                  onPressed: () {
                    // This triggers a rebuild of AuthGate
                    Navigator.of(context).pushReplacementNamed('/');
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text("Check Status"),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.supabaseGreen),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => AuthService().signOut(),
                  child: const Text("Logout & Exit", style: TextStyle(color: Colors.redAccent)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}