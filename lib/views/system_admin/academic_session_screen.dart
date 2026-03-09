import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart'; // Spankle Effect
import '../../core/constants.dart';

class AcademicSessionScreen extends StatefulWidget {
  const AcademicSessionScreen({super.key});

  @override
  State<AcademicSessionScreen> createState() => _AcademicSessionScreenState();
}

class _AcademicSessionScreenState extends State<AcademicSessionScreen> {
  final _supabase = Supabase.instance.client;
  final _yearController = TextEditingController();
  final _termController = TextEditingController();

  bool _isInitialLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _startInitialAudit();
  }

  Future<void> _startInitialAudit() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isInitialLoading = false);
  }

  // --- DATABASE LOGIC: ADD SESSION ---
  Future<void> _addSession() async {
    if (_yearController.text.isEmpty || _termController.text.isEmpty) return;

    setState(() => _isProcessing = true);
    try {
      await _supabase.from('academic_sessions').insert({
        'academic_year': _yearController.text.trim(),
        'term': _termController.text.trim(),
        'is_active': false,
      });
      _yearController.clear();
      _termController.clear();
      _showStatusSnackBar("NEW SESSION INITIALIZED", AppColors.supabaseGreen);
    } catch (e) {
      _showStatusSnackBar("ERROR: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- DATABASE LOGIC: ATOMIC TOGGLE ---
  Future<void> _toggleActive(Map<String, dynamic> session, bool currentVal) async {
    if (currentVal) return; // Don't allow toggling "OFF" an active session manually (must activate another)

    setState(() => _isProcessing = true);
    try {
      // 1. Deactivate ALL active sessions first (to respect your SQL Unique Index)
      await _supabase
          .from('academic_sessions')
          .update({'is_active': false})
          .eq('is_active', true);

      // 2. Activate the selected one
      await _supabase
          .from('academic_sessions')
          .update({'is_active': true})
          .eq('id', session['id']);

      _showStatusSnackBar("ACADEMIC CONTEXT UPDATED", AppColors.supabaseGreen);
    } catch (e) {
      _showStatusSnackBar("SYNC ERROR: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showStatusSnackBar(String message, Color color) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
        backgroundColor: color, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) {
      return Scaffold(
        backgroundColor: AppColors.supabaseBlack,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SpinKitPulse(color: AppColors.supabaseGreen, size: 80),
              const SizedBox(height: 20),
              Text("AUDITING SESSIONS...", style: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 3)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("SESSION CONFIGURATION", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        centerTitle: true,
        bottom: _isProcessing
            ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 2, backgroundColor: Colors.transparent))
            : null,
      ),
      body: Column(
        children: [
          _buildInputSection(),
          const Divider(color: Colors.white10, height: 1),
          Expanded(child: _buildSessionList()),
        ],
      ),
    );
  }

  // --- UI: INPUT PANEL ---
  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      color: AppColors.supabaseDark.withOpacity(0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("CREATE ACADEMIC TERM", style: TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _sessionInput(_yearController, "YEAR (2025/26)")),
              const SizedBox(width: 12),
              Expanded(child: _sessionInput(_termController, "TERM (TERM 1)")),
              const SizedBox(width: 12),
              _addButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sessionInput(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white10, fontSize: 9),
        filled: true, fillColor: AppColors.supabaseDark,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _addButton() {
    return Container(
      height: 50, width: 50,
      decoration: BoxDecoration(color: AppColors.supabaseGreen, borderRadius: BorderRadius.circular(12)),
      child: IconButton(
        icon: const Icon(Icons.add_rounded, color: Colors.black),
        onPressed: _addSession,
      ),
    );
  }

  // --- UI: SESSION LIST ---
  Widget _buildSessionList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      // FIX: Removed 'descending' from .stream()
      stream: _supabase.from('academic_sessions').stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1, backgroundColor: Colors.transparent),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text("NO SESSIONS ARCHIVED",
                style: TextStyle(color: Colors.white10, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
          );
        }

        // --- PROFESSIONAL SORTING ---
        // We sort locally to ensure the Active session is ALWAYS index 0
        final sessions = snapshot.data!;
        sessions.sort((a, b) {
          if (a['is_active'] == b['is_active']) {
            // If both are same status, sort by newest created_at
            return DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at']));
          }
          return a['is_active'] ? -1 : 1;
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          itemCount: sessions.length,
          itemBuilder: (context, i) {
            final session = sessions[i];
            final bool isActive = session['is_active'];

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isActive ? AppColors.supabaseGreen.withOpacity(0.05) : AppColors.supabaseDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive ? AppColors.supabaseGreen.withOpacity(0.4) : Colors.white.withOpacity(0.02),
                  width: isActive ? 1.5 : 1,
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                leading: Icon(
                  isActive ? Icons.bolt_rounded : Icons.history_toggle_off_rounded,
                  color: isActive ? AppColors.supabaseGreen : Colors.white10,
                ),
                title: Text(
                    session['academic_year'].toString().toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1)
                ),
                subtitle: Text(
                    session['term'].toString().toUpperCase(),
                    style: TextStyle(
                        color: isActive ? AppColors.supabaseGreen.withOpacity(0.7) : Colors.white24,
                        fontSize: 9,
                        fontWeight: FontWeight.bold
                    )
                ),
                trailing: Switch(
                  value: isActive,
                  activeColor: AppColors.supabaseGreen,
                  activeTrackColor: AppColors.supabaseGreen.withOpacity(0.2),
                  inactiveThumbColor: Colors.white10,
                  inactiveTrackColor: Colors.black26,
                  onChanged: (val) => _toggleActive(session, isActive),
                ),
              ),
            );
          },
        );
      },
    );
  }
}