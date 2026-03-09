import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart'; // Added for the pulse loader
import '../../core/constants.dart';
import 'admin_edit_appraisal_screen.dart';

class AdminAppraisalView extends StatefulWidget {
  const AdminAppraisalView({super.key});

  @override
  State<AdminAppraisalView> createState() => _AdminAppraisalViewState();
}

class _AdminAppraisalViewState extends State<AdminAppraisalView> {
  final _supabase = Supabase.instance.client;
  bool _isSyncing = true; // Controls the 4-second audit feel
  List<Map<String, dynamic>> _appraisals = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDataWithAudit(); // Trigger on initial open
  }

  // --- CORE LOADING LOGIC (4 SECOND DELAY) ---
  Future<void> _loadDataWithAudit() async {
    setState(() {
      _isSyncing = true;
      _errorMessage = null;
    });

    try {
      // 1. Start fetching data from Supabase immediately
      final response = await _supabase.from('appraisals').select('''
            *, 
            teacher:teacher_id (
              full_name,
              department
            )
          ''').order('created_at', ascending: false);

      // 2. Wait for the remainder of the 4 seconds to maintain the "Audit Feel"
      await Future.delayed(const Duration(seconds: 4));

      if (mounted) {
        setState(() {
          _appraisals = List<Map<String, dynamic>>.from(response);
          _isSyncing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isSyncing = false;
        });
      }
    }
  }

  // Handle Refresh Action (Refresh Button & Pull-to-Refresh)
  Future<void> _handleRefresh() async {
    await _loadDataWithAudit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("STAFF PERFORMANCE", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            Text("ADMIN AUDIT DASHBOARD", style: TextStyle(fontSize: 9, color: Colors.white38, fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _handleRefresh, // Trigger 4s load via button
            icon: const Icon(Icons.refresh, color: AppColors.supabaseGreen),
          )
        ],
      ),
      body: _isSyncing
          ? _buildLoadingState() // Pulse loader shown during the 4 seconds
          : RefreshIndicator(
        onRefresh: _handleRefresh, // Trigger 4s load via pull
        color: AppColors.supabaseGreen,
        backgroundColor: AppColors.supabaseDark,
        child: _errorMessage != null
            ? _buildErrorState(_errorMessage!)
            : _appraisals.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _appraisals.length,
          itemBuilder: (context, index) {
            final item = _appraisals[index];
            final teacher = item['teacher'];
            final bool isConfirmed = item['admin_confirmed'] ?? false;
            final int total = item['total_score'] ?? 0;

            return _buildPerformanceCard(context, item, teacher, isConfirmed, total);
          },
        ),
      ),
    );
  }

  // --- REPLICATED SPARKLE LOADING UI ---
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SpinKitPulse(
            color: AppColors.supabaseGreen,
            size: 60.0,
          ),
          const SizedBox(height: 20),
          Text(
            "SYNCHRONIZING PERFORMANCE AUDITS...",
            style: TextStyle(
                color: Colors.white.withOpacity(0.3),
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 2
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPerformanceCard(BuildContext context, Map<String, dynamic> item, dynamic teacher, bool isConfirmed, int total) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isConfirmed ? Colors.white.withOpacity(0.05) : AppColors.supabaseGreen.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AdminEditAppraisalScreen(appraisal: item),
            ),
          );
          if (result == true) _handleRefresh();
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: CircleAvatar(
          backgroundColor: isConfirmed ? Colors.white10 : AppColors.supabaseGreen.withOpacity(0.1),
          child: Icon(
            isConfirmed ? Icons.verified_user : Icons.pending_actions,
            color: isConfirmed ? Colors.blueAccent : AppColors.supabaseGreen,
            size: 20,
          ),
        ),
        title: Text(
          teacher != null ? teacher['full_name'] : "Unknown Staff",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(teacher != null ? teacher['department'] : "N/A",
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 8),
            Row(
              children: [
                _statusChip(isConfirmed),
                const SizedBox(width: 8),
                Text("${item['term']}", style: const TextStyle(color: Colors.white24, fontSize: 10)),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              "$total%",
              style: TextStyle(
                color: _getScoreColor(total),
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white10, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(bool confirmed) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: confirmed ? Colors.blue.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 3, backgroundColor: confirmed ? Colors.blue : Colors.orange),
          const SizedBox(width: 5),
          Text(
            confirmed ? "FINALIZED" : "PENDING AUDIT",
            style: TextStyle(
              color: confirmed ? Colors.blue : Colors.orange,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView( // Wrapped in ListView to allow pull-to-refresh on empty state
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.3),
        Center(
          child: Column(
            children: [
              Icon(Icons.assignment_outlined, size: 60, color: Colors.white.withOpacity(0.1)),
              const SizedBox(height: 16),
              const Text("No appraisals found.", style: TextStyle(color: Colors.white38)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
            const SizedBox(height: 16),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen),
              onPressed: _handleRefresh,
              child: const Text("Retry Connection", style: TextStyle(color: Colors.black)),
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.greenAccent;
    if (score >= 60) return Colors.orangeAccent;
    return Colors.redAccent;
  }
}