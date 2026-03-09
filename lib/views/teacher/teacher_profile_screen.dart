import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class TeacherProfileScreen extends StatefulWidget {
  const TeacherProfileScreen({super.key});

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _bioController;
  late TextEditingController _oldPassController;
  late TextEditingController _newPassController;
  late TextEditingController _confirmPassController;

  // Data holders with default values to prevent .toUpperCase() null errors
  String _email = "";
  String _staffId = "";
  String _department = "";

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _bioController = TextEditingController();
    _oldPassController = TextEditingController();
    _newPassController = TextEditingController();
    _confirmPassController = TextEditingController();
    _loadFullProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _loadFullProfile() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final data = await _supabase.from('profiles').select().eq('id', user.id).single();

      if (mounted) {
        setState(() {
          _email = user.email ?? "NOT SET";
          _staffId = data['staff_id'] ?? "PENDING";
          _department = data['department'] ?? "UNASSIGNED";

          _nameController.text = data['full_name'] ?? "";
          _phoneController.text = data['phone_number'] ?? "";
          _bioController.text = data['bio'] ?? "";
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Load Error: $e");
    }
  }

  // Feature: Discard changes and re-lock
  void _discardChanges() {
    _loadFullProfile(); // Re-fetch from DB
    setState(() {
      _isEditing = false;
      _oldPassController.clear();
      _newPassController.clear();
      _confirmPassController.clear();
    });
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final user = _supabase.auth.currentUser;

      if (_newPassController.text.isNotEmpty) {
        if (_newPassController.text != _confirmPassController.text) throw "Passwords do not match";
        if (_oldPassController.text.isEmpty) throw "Current password required";

        await _supabase.auth.signInWithPassword(email: user!.email!, password: _oldPassController.text.trim());
        await _supabase.auth.updateUser(UserAttributes(password: _newPassController.text.trim()));
      }

      await _supabase.from('profiles').update({
        'full_name': _nameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'bio': _bioController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user!.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PROFILE SYNCHRONIZED"), backgroundColor: AppColors.supabaseGreen));
        setState(() {
          _isEditing = false;
          _isSaving = false;
        });
        _oldPassController.clear(); _newPassController.clear(); _confirmPassController.clear();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().toUpperCase()), backgroundColor: Colors.redAccent));
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        title: const Text("IDENTITY SETTINGS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        centerTitle: true,
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _discardChanges,
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 20),
            ),
          IconButton(
            onPressed: () => setState(() => _isEditing = !_isEditing),
            icon: Icon(
              _isEditing ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
              color: _isEditing ? AppColors.supabaseGreen : Colors.white24,
              size: 20,
            ),
          )
        ],
      ),
      body: _isLoading ? const Center(child: SpinKitPulse(color: AppColors.supabaseGreen)) : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionLabel("SYSTEM CREDENTIALS"),
              _buildReadOnlyBadge("STAFF ID", _staffId, Icons.fingerprint_rounded),
              _buildReadOnlyBadge("OFFICIAL EMAIL", _email, Icons.alternate_email_rounded),
              _buildReadOnlyBadge("DEPARTMENT", _department, Icons.account_tree_outlined),

              const SizedBox(height: 32),
              _sectionLabel("PERSONAL INFORMATION"),
              _buildField("LEGAL NAME", _nameController, Icons.badge_outlined),
              _buildField("CONTACT", _phoneController, Icons.phone_android),
              _buildField("BIO", _bioController, Icons.history_edu, maxLines: 3),

              const SizedBox(height: 32),
              _sectionLabel("SECURITY UPDATE"),
              _buildPassField("CURRENT PASSWORD", _oldPassController, _obscureOld, () => setState(() => _obscureOld = !_obscureOld)),
              const SizedBox(height: 12),
              _buildPassField("NEW PASSWORD", _newPassController, _obscureNew, () => setState(() => _obscureNew = !_obscureNew)),
              const SizedBox(height: 12),
              _buildPassField("CONFIRM NEW PASSWORD", _confirmPassController, _obscureConfirm, () => setState(() => _obscureConfirm = !_obscureConfirm)),

              const SizedBox(height: 48),
              if (_isEditing) _buildSaveButton(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // FIX: Added Null Safety to String formatting
  Widget _buildReadOnlyBadge(String label, String value, IconData icon) {
    // Ensure value is never null before calling toUpperCase()
    final String displayValue = value.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.02)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white24, size: 18),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.white24, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1)),
              Text(displayValue, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField(String l, TextEditingController c, IconData i, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: c,
        enabled: _isEditing,
        maxLines: maxLines,
        style: TextStyle(color: _isEditing ? Colors.white : Colors.white38, fontSize: 13),
        decoration: _inputDeco(l, i),
      ),
    );
  }

  Widget _buildPassField(String l, TextEditingController c, bool o, VoidCallback onT) {
    return TextFormField(
      controller: c,
      enabled: _isEditing,
      obscureText: o,
      style: TextStyle(color: _isEditing ? Colors.white : Colors.white38, fontSize: 13),
      decoration: _inputDeco(l, Icons.security).copyWith(
        suffixIcon: _isEditing ? IconButton(
          icon: Icon(o ? Icons.visibility_off : Icons.visibility, color: Colors.white10, size: 16),
          onPressed: onT,
        ) : null,
      ),
    );
  }

  InputDecoration _inputDeco(String l, IconData i) {
    return InputDecoration(
      labelText: l,
      labelStyle: const TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold),
      prefixIcon: Icon(i, color: _isEditing ? AppColors.supabaseGreen : Colors.white24, size: 18),
      filled: true,
      fillColor: _isEditing ? AppColors.supabaseDark : Colors.transparent,
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(0.02))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.supabaseGreen, width: 0.5)),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _handleUpdate,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.supabaseGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isSaving
            ? const SpinKitThreeBounce(color: AppColors.supabaseBlack, size: 18)
            : const Text("COMMIT CHANGES", style: TextStyle(color: AppColors.supabaseBlack, fontWeight: FontWeight.w900, fontSize: 11)),
      ),
    );
  }

  Widget _sectionLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12.0, left: 4),
    child: Text(t, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
  );
}