import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';
import '../reports/staff_dossier_screen.dart'; // Import the new screen

class IndividualReportScreen extends StatefulWidget {
  const IndividualReportScreen({super.key});

  @override
  State<IndividualReportScreen> createState() => _IndividualReportScreenState();
}

class _IndividualReportScreenState extends State<IndividualReportScreen> {
  final _supabase = Supabase.instance.client;
  String _searchQuery = "";
  String _filterStatus = "ALL";
  String? _expandedId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("EXECUTIVE AUDIT DIRECTORY",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: AppColors.supabaseDark,
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildTopFilterBar(),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _supabase.from('staff_performance_audit').stream(primaryKey: ['id']),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("SYNC ERROR", style: TextStyle(color: Colors.red)));
                if (!snapshot.hasData) return const Center(child: SpinKitPulse(color: AppColors.supabaseGreen));

                final list = snapshot.data!.where((item) {
                  final name = (item['teacher_name'] ?? "").toString().toLowerCase();
                  final id = item['teacher_id'].toString().toLowerCase();
                  final matchesSearch = name.contains(_searchQuery.toLowerCase()) || id.contains(_searchQuery.toLowerCase());
                  final matchesStatus = _filterStatus == "ALL" ||
                      (_filterStatus == "FINALIZED" && item['admin_confirmed'] == true) ||
                      (_filterStatus == "PENDING" && item['admin_confirmed'] == false);
                  return matchesSearch && matchesStatus;
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) => _buildExpandableReportCard(list[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopFilterBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: "Search staff name...",
              hintStyle: const TextStyle(color: Colors.white10),
              prefixIcon: const Icon(Icons.search, color: Colors.blueAccent, size: 18),
              filled: true,
              fillColor: AppColors.supabaseBlack,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _filterChip("ALL"),
              const SizedBox(width: 8),
              _filterChip("FINALIZED"),
              const SizedBox(width: 8),
              _filterChip("PENDING"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label) {
    bool isSelected = _filterStatus == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filterStatus = label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blueAccent.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? Colors.blueAccent : Colors.white.withOpacity(0.05)),
          ),
          child: Center(
            child: Text(label, style: TextStyle(color: isSelected ? Colors.blueAccent : Colors.white24, fontSize: 9, fontWeight: FontWeight.w900)),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandableReportCard(Map<String, dynamic> data) {
    final String id = data['id'].toString();
    final bool isExpanded = _expandedId == id;
    final bool isFinal = data['admin_confirmed'] == true;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isExpanded ? Colors.blueAccent.withOpacity(0.3) : Colors.white.withOpacity(0.03)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expandedId = isExpanded ? null : id),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: isFinal ? AppColors.supabaseGreen : Colors.orangeAccent, shape: BoxShape.circle)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((data['teacher_name'] ?? "UNKNOWN").toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        Text("TERM: ${data['term'] ?? '1'}", style: const TextStyle(color: Colors.white10, fontSize: 9)),
                      ],
                    ),
                  ),
                  Text("${data['total_score']}%", style: TextStyle(color: isFinal ? AppColors.supabaseGreen : Colors.orangeAccent, fontWeight: FontWeight.w900, fontSize: 18)),
                  Icon(isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.white10),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 20),
                  _buildMetricBento(data),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => StaffDossierScreen(appraisal: data))),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.05),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text("FULL DOSSIER", style: TextStyle(fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetricBento(Map<String, dynamic> data) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 2.2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        _metricTile("ATTENDANCE", "${data['attendance_score']}/10", Icons.event_available),
        _metricTile("KPI ACCURACY", "${data['total_score']}%", Icons.insights),
        _metricTile("TERM", "${data['term']}", Icons.calendar_today),
        _metricTile("CONFIRMED", data['admin_confirmed'] == true ? "YES" : "NO", Icons.verified),
      ],
    );
  }

  Widget _metricTile(String label, String value, IconData icon) {
    return Container(
      decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center, // Centering contents
        children: [
          Icon(icon, color: Colors.blueAccent, size: 14),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white10, fontSize: 7, fontWeight: FontWeight.w900)),
          Text(value, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}