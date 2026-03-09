import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../core/constants.dart';

class AIStaffDeepDive extends StatefulWidget {
  const AIStaffDeepDive({super.key});

  @override
  State<AIStaffDeepDive> createState() => _AIStaffDeepDiveState();
}

class _AIStaffDeepDiveState extends State<AIStaffDeepDive> {
  final _supabase = Supabase.instance.client;
  late final GenerativeModel _model;

  // Track loading state per record
  final Set<String> _loadingIds = {};
  // Track expanded card
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    // Initialize with the stable 2026 Gemini 2.0/2.5 Flash model
    _model = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: dotenv.env['GEMINI_API_KEY'] ?? '',
    );
  }

  /// Triggers Gemini and persists the strategy to Supabase
  Future<void> _runAndSaveAudit(Map<String, dynamic> data) async {
    final String recordId = data['id'].toString();
    final String staffName = data['teacher_name'] ?? data['profiles']?['full_name'] ?? 'ID: ${data['teacher_id']}';

    setState(() {
      _loadingIds.add(recordId);
      _expandedId = recordId; // Auto-expand focus
    });

    try {
      final prompt = """
        Context: Professional Staff Appraisal for $staffName.
        KPI Score: ${data['total_score']}%. 
        Attendance: ${data['attendance_score']}/10.
        
        Task: Provide a 3-part professional executive strategy:
        1. COMMENDATION: Core strengths based on these metrics.
        2. PROCEDURE: Specific pedagogical growth steps.
        3. SOLUTION: Administrative action or final decision.
        
        Format: Use bold headers and professional bullet points. Keep it concise.
      """;

      final response = await _model.generateContent([Content.text(prompt)]);

      // Robust text extraction from parts
      final aiText = response.candidates.first.content.parts
          .whereType<TextPart>()
          .map((p) => p.text)
          .join("\n");

      if (aiText.isNotEmpty) {
        // Update the base table. The View will update automatically.
        await _supabase
            .from('appraisals')
            .update({'ai_strategy': aiText})
            .eq('id', recordId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Audit synchronized to cloud database"),
              backgroundColor: AppColors.supabaseGreen,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Gemini Error: $e");
    } finally {
      if (mounted) setState(() => _loadingIds.remove(recordId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("NEURAL PERFORMANCE AUDIT",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: AppColors.supabaseDark,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        // Use the VIEW here for perfect staff name identification
        stream: _supabase
            .from('staff_performance_audit')
            .stream(primaryKey: ['id'])
            .order('total_score', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Stream Error: Check if View exists", style: TextStyle(color: Colors.red)));
          if (!snapshot.hasData) return const Center(child: SpinKitPulse(color: Colors.blueAccent));

          final data = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            itemCount: data.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return _buildAuditHeader(data.length);
              return _buildExpandableAICard(data[index - 1]);
            },
          );
        },
      ),
    );
  }

  Widget _buildAuditHeader(int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24, left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("EXECUTIVE INTELLIGENCE PANEL",
              style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Text("Synthesizing data for $count performance records.",
              style: const TextStyle(color: Colors.white24, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildExpandableAICard(Map<String, dynamic> appraisal) {
    final String id = appraisal['id'].toString();
    final bool isLoading = _loadingIds.contains(id);
    final String? savedStrategy = appraisal['ai_strategy'];
    final bool isExpanded = _expandedId == id;
    final int score = appraisal['total_score'] ?? 0;

    // Robust name identification
    final String staffName = appraisal['teacher_name'] ?? appraisal['profiles']?['full_name'] ?? "ID: ${appraisal['teacher_id']}";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isExpanded ? Colors.blueAccent.withOpacity(0.4) : Colors.white.withOpacity(0.05),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Collapsed Header
          InkWell(
            onTap: () => setState(() => _expandedId = isExpanded ? null : id),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _buildScoreIndicator(score),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(staffName.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                        const SizedBox(height: 4),
                        Text(savedStrategy != null ? "✓ CLOUD SYNCED" : "AWAITING NEURAL ANALYSIS",
                            style: TextStyle(
                                color: savedStrategy != null ? AppColors.supabaseGreen : Colors.white10,
                                fontSize: 9, fontWeight: FontWeight.bold
                            )),
                      ],
                    ),
                  ),
                  Icon(isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Colors.white10, size: 20),
                ],
              ),
            ),
          ),

          // Expanded Content Section
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
              child: Column(
                children: [
                  const Divider(color: Colors.white10, height: 1),
                  const SizedBox(height: 16),
                  if (savedStrategy == null && !isLoading)
                    _buildEmptyState(appraisal)
                  else if (isLoading)
                    _buildLoadingState()
                  else
                    _buildResultState(savedStrategy!, appraisal),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Map<String, dynamic> appraisal) {
    return Column(
      children: [
        const Text("Executive strategy has not been generated for this record.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _runAndSaveAudit(appraisal),
            icon: const Icon(Icons.bolt, size: 16),
            label: const Text("GENERATE NEURAL STRATEGY", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          SpinKitFoldingCube(color: Colors.blueAccent, size: 24),
          SizedBox(height: 20),
          Text("GENERATING STRATEGIC INSIGHTS...",
              style: TextStyle(color: Colors.blueAccent, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildResultState(String strategy, Map<String, dynamic> appraisal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("STRATEGIC RECOMMENDATION",
                style: TextStyle(color: Colors.blueAccent, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
            IconButton(
              onPressed: () => _runAndSaveAudit(appraisal),
              icon: const Icon(Icons.refresh, size: 14, color: Colors.white24),
              tooltip: "Re-run Audit",
            )
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.02)),
          ),
          child: Text(strategy,
              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12, height: 1.6, letterSpacing: 0.2)),
        ),
      ],
    );
  }

  Widget _buildScoreIndicator(int score) {
    Color statusColor = score >= 75 ? AppColors.supabaseGreen : (score >= 50 ? Colors.blueAccent : Colors.redAccent);
    return Container(
      height: 44, width: 44,
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.05),
        shape: BoxShape.circle,
        border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5),
      ),
      child: Center(
        child: Text("$score", style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, fontSize: 14)),
      ),
    );
  }
}