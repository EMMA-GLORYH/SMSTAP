import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';
import '../../services/export_service.dart';
import 'individual_report_screen.dart';
import 'ai_staff_deep_dive.dart'; // Ensure this exists for the Neural Audit module

class AppraisalAnalyticsHub extends StatefulWidget {
  const AppraisalAnalyticsHub({super.key});

  @override
  State<AppraisalAnalyticsHub> createState() => _AppraisalAnalyticsHubState();
}

class _AppraisalAnalyticsHubState extends State<AppraisalAnalyticsHub> {
  final _supabase = Supabase.instance.client;
  bool _isSyncing = true;

  @override
  void initState() {
    super.initState();
    _performSystemSync();
  }

  Future<void> _performSystemSync() async {
    setState(() => _isSyncing = true);
    // Simulate deep data aggregation
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) setState(() => _isSyncing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("INTELLIGENCE HUB",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _performSystemSync,
            icon: const Icon(Icons.sync_rounded, color: AppColors.supabaseGreen, size: 20),
          )
        ],
      ),
      body: _isSyncing
          ? _buildLoadingState()
          : StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('appraisals').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _buildLoadingState();
          final data = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildSectionLabel("GLOBAL PERFORMANCE INDEX"),
              const SizedBox(height: 12),
              _buildSystemOverviewCard(data),

              const SizedBox(height: 32),
              _buildSectionLabel("STRATEGIC MODULES"),
              const SizedBox(height: 12),

              _buildModuleTile(
                  "Neural Audit Engine",
                  "AI-driven staff commendations & growth solutions.",
                  Icons.psychology_outlined,
                  AppColors.supabaseGreen,
                      () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AIStaffDeepDive()))
              ),

              _buildModuleTile(
                  "Individual Deep-Dive",
                  "Search and filter granular performance history.",
                  Icons.person_search_outlined,
                  Colors.blueAccent,
                      () => Navigator.push(context, MaterialPageRoute(builder: (c) => const IndividualReportScreen()))
              ),

              _buildModuleTile(
                  "Documentation Center",
                  "Export reports to PDF and Excel formats.",
                  Icons.file_download_outlined,
                  Colors.orangeAccent,
                      () => _showExportSheet(context, data)
              ),
            ],
          );
        },
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSystemOverviewCard(List<Map<String, dynamic>> data) {
    double total = 0;
    for (var item in data) { total += (item['total_score'] ?? 0); }
    double avg = data.isEmpty ? 0 : total / data.length;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Text("${avg.toStringAsFixed(1)}%",
              style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 48, fontWeight: FontWeight.w900)),
          const Text("AGGREGATE EFFICIENCY SCORE",
              style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statMini("Total Audits", "${data.length}"),
              _statMini("Verified", "${data.where((e) => e['admin_confirmed'] == true).length}"),
              _statMini("Top Score", "${data.isEmpty ? 0 : data.map((e) => e['total_score']).reduce((a, b) => a > b ? a : b)}%"),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildModuleTile(String title, String desc, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.02)),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(desc, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white10, size: 12),
      ),
    );
  }

  void _showExportSheet(BuildContext context, List<Map<String, dynamic>> data) {
    showModalBottomSheet(
      backgroundColor: AppColors.supabaseDark,
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("EXPORT DOCUMENT ENGINE",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _exportButton(Icons.picture_as_pdf, "PDF DATA", () {
                  if(data.isNotEmpty) ExportService.generateExecutiveDossier(data.first);
                }),
                _exportButton(Icons.table_chart, "FULL EXCEL", () {
                  ExportService.generateComprehensiveExcel(data);
                }),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _exportButton(IconData i, String l, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.supabaseBlack, borderRadius: BorderRadius.circular(12)),
          child: Icon(i, color: AppColors.supabaseGreen, size: 28),
        ),
        const SizedBox(height: 8),
        Text(l, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
      ],
    ),
  );

  Widget _statMini(String label, String val) => Column(
    children: [
      Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      Text(label, style: const TextStyle(color: Colors.white24, fontSize: 8)),
    ],
  );

  Widget _buildSectionLabel(String text) => Text(text,
      style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5));

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SpinKitPulse(color: AppColors.supabaseGreen, size: 60.0),
          const SizedBox(height: 20),
          Text("SYNCHRONIZING ANALYTICS CORE...",
              style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
        ],
      ),
    );
  }
}