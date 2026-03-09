import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../services/export_service.dart';

class StaffDossierScreen extends StatelessWidget {
  final Map<String, dynamic> appraisal;
  const StaffDossierScreen({super.key, required this.appraisal});

  @override
  Widget build(BuildContext context) {
    // Ensuring the score is parsed correctly from the 'total_score' column
    final int score = int.tryParse(appraisal['total_score']?.toString() ?? '0') ?? 0;

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: Text(
            appraisal['teacher_name']?.toString().toUpperCase() ?? "DOSSIER",
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)
        ),
        backgroundColor: AppColors.supabaseDark,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: AppColors.supabaseGreen),
            onPressed: () => ExportService.generateExecutiveDossier(appraisal),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildCircularScore(score),
            const SizedBox(height: 32),

            // SECTION 1: ACADEMICS
            _section("ACADEMIC PREP (NORMALIZED)", [
              _tile("Prep Index", "${appraisal['normalized_academic_score'] ?? 0}/30", Icons.school),
              _tile("English Use", "${appraisal['english_usage_score'] ?? 0}/7", Icons.translate),
            ]),

            // SECTION 2: CONDUCT
            _section("CONDUCT & ORDER", [
              _tile("Attendance", "${appraisal['attendance_score'] ?? 0}/5", Icons.calendar_today),
              _tile("Punctuality", "${appraisal['punctuality_score'] ?? 0}/5", Icons.timer_outlined),
              _tile("Orderliness", "${appraisal['orderliness_score'] ?? 0}/8", Icons.checklist_rtl),
              _tile("Policy Sup.", "${appraisal['policy_support_score'] ?? 0}/5", Icons.gavel),
            ]),

            // SECTION 3: ENVIRONMENT
            _section("ENVIRONMENT & WELFARE", [
              _tile("Cleanliness", "${appraisal['cleanliness_score'] ?? 0}/7", Icons.cleaning_services),
              _tile("Bus Assist.", "${appraisal['bus_assistance_score'] ?? 0}/7", Icons.bus_alert),
              _tile("Safety", "${appraisal['safety_comfort_score'] ?? 0}/6", Icons.health_and_safety),
              _tile("Fee Follow", "${appraisal['fee_followup_score'] ?? 0}/5", Icons.monetization_on),
            ]),

            // SECTION 4: ENGAGEMENT
            _section("CO-CURRICULAR ENGAGEMENT", [
              _tile("Sports/Clubs", "${appraisal['sports_clubs_score'] ?? 0}/5", Icons.sports_soccer),
              _tile("Cultural", "${appraisal['cultural_involvement_score'] ?? 0}/5", Icons.theater_comedy),
              _tile("Events", "${appraisal['event_support_score'] ?? 0}/5", Icons.celebration),
            ]),

            const SizedBox(height: 24),
            _note("STRENGTHS OBSERVED", appraisal['strengths_observed']),
            _note("AREAS FOR IMPROVEMENT", appraisal['areas_for_improvement']),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularScore(int score) {
    return Column(children: [
      Stack(alignment: Alignment.center, children: [
        SizedBox(height: 110, width: 110, child: CircularProgressIndicator(value: score/100, strokeWidth: 12, color: AppColors.supabaseGreen, backgroundColor: Colors.white10)),
        Text("$score%", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 12),
      Text("${appraisal['academic_year'] ?? ''} - ${appraisal['term'] ?? ''}",
          style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _section(String title, List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(title, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5))),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.1, children: items),
      const SizedBox(height: 20),
    ],
  );

  Widget _tile(String l, String v, IconData i) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(16)),
    child: Row(children: [
      Icon(i, color: Colors.blueAccent, size: 16),
      const SizedBox(width: 12),
      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: const TextStyle(color: Colors.white24, fontSize: 8), overflow: TextOverflow.ellipsis),
        Text(v, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ]))
    ]),
  );

  Widget _note(String t, String? c) => Container(
    width: double.infinity, margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.03))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, // FIXED: Changed from ColumnAxisAlignment to CrossAxisAlignment
      children: [
        Text(t, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(c ?? "No observation recorded.", style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.5)),
      ],
    ),
  );
}