import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();

  String? _selectedDepartment;
  bool _wantsToBeDeptHead = false;
  bool _isLoading = false;
  bool _obscurePass = true;

  void _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PASSWORDS DO NOT MATCH"), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // THIS CALL NOW MATCHES THE UPDATED AUTH SERVICE
      await AuthService().signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        department: _selectedDepartment!,
        wantsToBeDeptHead: _wantsToBeDeptHead,
        bio: _bioController.text.trim(),
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("REGISTRATION FAILED: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("STAFF REGISTRATION",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        centerTitle: true,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel("PERSONAL IDENTITY"),
                  _buildField("FULL NAME", _nameController, Icons.person_outline),
                  _buildField("PHONE NUMBER", _phoneController, Icons.phone_android, type: TextInputType.phone),
                  _buildField("PROFESSIONAL BIO (OPTIONAL)", _bioController, Icons.description_outlined, maxLines: 3),

                  const SizedBox(height: 32),
                  _sectionLabel("ACADEMIC PLACEMENT"),
                  _buildDropdown(),
                  _buildDeptHeadSwitch(),

                  const SizedBox(height: 32),
                  _sectionLabel("SECURITY CREDENTIALS"),
                  _buildField("EMAIL ADDRESS", _emailController, Icons.alternate_email, type: TextInputType.emailAddress),
                  _buildPasswordField("CREATE PASSWORD", _passwordController),
                  _buildPasswordField("CONFIRM PASSWORD", _confirmPasswordController),

                  const SizedBox(height: 40),
                  _buildRegisterButton(),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildField(String label, TextEditingController controller, IconData icon, {TextInputType type = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _inputDeco(label, icon),
        validator: (val) => (maxLines == 1 && (val == null || val.isEmpty)) ? "Required" : null,
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: _obscurePass,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _inputDeco(label, Icons.lock_outline).copyWith(
          suffixIcon: IconButton(
            icon: Icon(_obscurePass ? Icons.visibility_off : Icons.visibility, color: Colors.white10, size: 16),
            onPressed: () => setState(() => _obscurePass = !_obscurePass),
          ),
        ),
        validator: (val) => (val == null || val.length < 6) ? "Min 6 chars" : null,
      ),
    );
  }

  Widget _buildDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: _selectedDepartment,
        dropdownColor: AppColors.supabaseDark,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _inputDeco("DEPARTMENT", Icons.business_outlined),
        items: AppConstants.departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
        onChanged: (v) => setState(() => _selectedDepartment = v),
        validator: (val) => val == null ? "Select Department" : null,
      ),
    );
  }

  Widget _buildDeptHeadSwitch() {
    return Container(
      decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(16)),
      child: SwitchListTile(
        title: const Text("APPLY FOR HOD POSITION",
            style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold)),
        value: _wantsToBeDeptHead,
        activeColor: AppColors.supabaseGreen,
        onChanged: (v) => setState(() => _wantsToBeDeptHead = v),
      ),
    );
  }

  Widget _buildRegisterButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleSignUp,
        style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.supabaseGreen,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
        ),
        child: const Text("INITIALIZE ACCOUNT",
            style: TextStyle(color: AppColors.supabaseBlack, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.5)),
      ),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold),
      prefixIcon: Icon(icon, color: AppColors.supabaseGreen, size: 18),
      filled: true,
      fillColor: AppColors.supabaseDark,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.supabaseGreen, width: 0.5)),
    );
  }

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 12),
    child: Text(t, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
  );

  Widget _buildLoadingOverlay() => Container(
      color: Colors.black87,
      child: const Center(child: SpinKitFoldingCube(color: AppColors.supabaseGreen, size: 40))
  );
}