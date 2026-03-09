import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class StaffVerificationScreen extends StatefulWidget {
  const StaffVerificationScreen({super.key});

  @override
  State<StaffVerificationScreen> createState() => _StaffVerificationScreenState();
}

class _StaffVerificationScreenState extends State<StaffVerificationScreen> {
  final _supabase = Supabase.instance.client;
  bool _isInitialLoading = true;
  bool _isProcessing = false;
  String _loadingMessage = "INITIALIZING...";

  @override
  void initState() {
    super.initState();
    _startSpankleAudit();
  }

  Future<void> _startSpankleAudit() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isInitialLoading = false);
  }

  // --- 1. APPROVE LOGIC ---
  Future<void> _approveStaff(String userId) async {
    setState(() {
      _isProcessing = true;
      _loadingMessage = "ENCRYPTING ACCESS...";
    });
    try {
      await _supabase.from('profiles').update({'is_active': true}).eq('id', userId);
      await Future.delayed(const Duration(seconds: 2));
      _showStatusSnackBar("STAFF GRANTED ACCESS", AppColors.supabaseGreen);
    } catch (e) {
      _showStatusSnackBar("VERIFICATION FAILED: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- 2. PERMANENT DELETE LOGIC ---
  Future<void> _declineStaff(String userId, String name) async {
    final bool? confirm = await _showConfirmDialog(name);

    if (confirm == true) {
      setState(() {
        _isProcessing = true;
        _loadingMessage = "PURGING CORE DATA...";
      });
      try {
        await _supabase.from('profiles').delete().eq('id', userId);
        // The requested 5-second "Deep Clean" delay
        await Future.delayed(const Duration(seconds: 5));
        _showStatusSnackBar("RECORD PERMANENTLY ERASED", Colors.orange);
      } catch (e) {
        _showStatusSnackBar("PURGE ERROR: $e", Colors.redAccent);
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<bool?> _showConfirmDialog(String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.supabaseDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("TERMINATE APPLICATION?",
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
        content: Text("Proceeding will wipe $name from the system registry.",
            style: const TextStyle(color: Colors.white38, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("CANCEL")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("CONFIRM PURGE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showStatusSnackBar(String message, Color color) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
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
              Text("AUDITING PENDING STAFF...",
                  style: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 3)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("PENDING VERIFICATIONS",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        centerTitle: true,
        elevation: 0,
        bottom: _isProcessing
            ? const PreferredSize(
            preferredSize: Size.fromHeight(2),
            child: LinearProgressIndicator(color: AppColors.supabaseGreen, backgroundColor: Colors.transparent, minHeight: 2))
            : null,
      ),
      body: _buildStaffList(),
    );
  }

  Widget _buildStaffList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('profiles').stream(primaryKey: ['id']).eq('is_active', false),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1));
        }

        final pending = snapshot.data ?? [];
        if (pending.isEmpty) {
          return Center(child: Text("REGISTRY CLEAR",
              style: TextStyle(color: Colors.white.withOpacity(0.05), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 5)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: pending.length,
          itemBuilder: (context, index) {
            final staff = pending[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.supabaseDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.03)),
              ),
              child: ListTile(
                onTap: () => _showStaffDetails(staff),
                leading: CircleAvatar(
                  backgroundColor: AppColors.supabaseBlack,
                  child: Text(staff['full_name'][0], style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
                ),
                title: Text(staff['full_name'].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                subtitle: Text(staff['department'].toString().toUpperCase(),
                    style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white10),
              ),
            );
          },
        );
      },
    );
  }

  // --- DETAILS MODAL ---
  void _showStaffDetails(Map<String, dynamic> staff) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.supabaseDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 25),
              _detailRow(Icons.person, "FULL NAME", staff['full_name']),
              _detailRow(Icons.phone, "CONTACT", staff['phone_number'] ?? "UNLISTED"),
              _detailRow(Icons.lan, "DEPARTMENT", staff['department']),
              const SizedBox(height: 40),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent.withOpacity(0.1), elevation: 0),
                      onPressed: () { Navigator.pop(context); _declineStaff(staff['id'], staff['full_name']); },
                      child: const Text("PURGE", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen),
                      onPressed: () { Navigator.pop(context); _approveStaff(staff['id']); },
                      child: const Text("APPROVE", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.supabaseGreen, size: 18),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900)),
              Text(value.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}