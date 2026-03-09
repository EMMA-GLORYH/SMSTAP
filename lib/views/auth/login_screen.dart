import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';
import '../../widgets/status_widgets.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'account_pending_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  final String _appVersion = "v1.0.2";

  // --- SNACKBAR HELPER ---
  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // --- LOGIN LOGIC ---
  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        await AuthService().signIn(
            _emailController.text.trim(),
            _passwordController.text.trim()
        );

        // Optional: Keep the flag for future use (e.g., personalized welcome)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('has_logged_in_before', true);

        final profile = await AuthService().getCurrentProfile();

        if (mounted) {
          setState(() => _isLoading = false);
          if (profile != null && !profile.isActive && !profile.isSystemAdmin) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (c) => const AccountPendingScreen()),
                  (route) => false,
            );
          }
          // Note: If active, the AuthGate in main.dart handles the transition.
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          _handleError(e);
        }
      }
    }
  }

  void _handleError(dynamic e) {
    String message = "Authentication failed. Check credentials.";
    if (e.toString().contains("invalid login credentials")) {
      message = "Incorrect email or password.";
    }
    _showSnackBar(message, Colors.redAccent);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      body: Stack(
        children: [
          _buildBackgroundAesthetic(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // --- LOGO SECTION ---
                      _buildLogo(),
                      const SizedBox(height: 10),
                      const Text("SMSTAP",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 4)),
                      const Text("SECURE STAFF PORTAL",
                          style: TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 2)),

                      const SizedBox(height: 60),

                      // --- INPUT FIELDS ---
                      _buildTextField(_emailController, "NODE EMAIL", Icons.alternate_email_rounded, false),
                      const SizedBox(height: 25),
                      _buildTextField(_passwordController, "ACCESS KEY", Icons.lock_open_rounded, true),

                      const SizedBox(height: 15),
                      _buildForgotPasswordLink(),

                      const SizedBox(height: 40),

                      // --- ACTION BUTTON ---
                      _buildLoginButton(),

                      const SizedBox(height: 60),

                      // --- FOOTER ---
                      _buildFooterLinks(),

                      const SizedBox(height: 20),
                      Text("SYSTEM VERSION $_appVersion",
                          style: const TextStyle(color: Colors.white10, fontSize: 8, letterSpacing: 1)),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Custom Loading Overlay from your status_widgets.dart
          if (_isLoading) const AppLoadingOverlay(message: "ESTABLISHING SECURE CONNECTION..."),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildBackgroundAesthetic() {
    return Positioned(
      top: -100,
      right: -100,
      child: CircleAvatar(radius: 150, backgroundColor: AppColors.supabaseGreen.withOpacity(0.03)),
    );
  }

  Widget _buildLogo() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.1), width: 1),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        height: 80,
        width: 80,
        // Fallback icon if the image fails to load or isn't in assets yet
        errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.account_tree_outlined,
            color: AppColors.supabaseGreen,
            size: 60
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isPassword) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? _obscurePassword : false,
      style: const TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 1),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2),
        prefixIcon: Icon(icon, color: AppColors.supabaseGreen, size: 18),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white10, size: 18),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ) : null,
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.supabaseGreen)),
      ),
      validator: (v) => v!.isEmpty ? "REQUIRED" : null,
    );
  }

  Widget _buildForgotPasswordLink() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const ForgotPasswordScreen())),
        child: const Text("FORGOT KEY?", style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildLoginButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _handleLogin,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 55),
        backgroundColor: AppColors.supabaseGreen,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: const Text("ESTABLISH CONNECTION", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
    );
  }

  Widget _buildFooterLinks() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("NEW STAFF?", style: TextStyle(color: Colors.white24, fontSize: 10)),
        TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const RegisterScreen())),
          child: const Text("INITIALIZE ACCOUNT",
              style: TextStyle(color: AppColors.supabaseGreen, fontSize: 10, fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }
}