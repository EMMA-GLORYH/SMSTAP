import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import 'appraisal_details_screen.dart'; // Ensure this import is correct

class AppraisalHistoryScreen extends StatefulWidget {
  const AppraisalHistoryScreen({super.key});

  @override
  State<AppraisalHistoryScreen> createState() => _AppraisalHistoryScreenState();
}

class _AppraisalHistoryScreenState extends State<AppraisalHistoryScreen> {
  final _supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final userId = _supabase.auth.currentUser?.id;

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("PERFORMANCE HISTORY",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.supabaseGreen),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase
            .from('appraisals')
            .stream(primaryKey: ['id'])
            .eq('teacher_id', userId ?? '')
            .order('created_at'),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1);
          }

          final list = snapshot.data ?? [];
          if (list.isEmpty) {
            return const Center(
              child: Text("NO APPRAISALS ON RECORD",
                  style: TextStyle(color: Colors.white10, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final appraisal = list[index];
              return _AppraisalExpandableCard(appraisal: appraisal);
            },
          );
        },
      ),
    );
  }
}

class _AppraisalExpandableCard extends StatelessWidget {
  final Map<String, dynamic> appraisal;
  const _AppraisalExpandableCard({required this.appraisal});

  @override
  Widget build(BuildContext context) {
    final String termLabel = "${appraisal['academic_year']} | ${appraisal['term']}".toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.02)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          iconColor: AppColors.supabaseGreen,
          collapsedIconColor: Colors.white10,
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          title: Text(termLabel,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
          subtitle: Row(
            children: [
              Text("SCORE: ${appraisal['total_score'] ?? 'N/A'}",
                  style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              if (appraisal['admin_confirmed'] == true)
                const Icon(Icons.verified_user_rounded, color: AppColors.supabaseGreen, size: 10),
            ],
          ),
          children: [
            _AppraisalDetailLoader(
              appraisalId: appraisal['id'],
              termLabel: termLabel,
            ),
          ],
        ),
      ),
    );
  }
}

class _AppraisalDetailLoader extends StatelessWidget {
  final String appraisalId;
  final String termLabel;
  const _AppraisalDetailLoader({required this.appraisalId, required this.termLabel});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return FutureBuilder<List<dynamic>>(
      future: Future.wait<dynamic>([
        supabase.from('appraisals').select().eq('id', appraisalId).single(),
        supabase.from('subject_appraisals').select().eq('appraisal_id', appraisalId),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1),
          );
        }

        final prof = snapshot.data![0] as Map<String, dynamic>;
        final subjects = snapshot.data![1] as List<dynamic>;

        return Padding(
          padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(color: Colors.white10),
              _sectionLabel("SUMMARY"),
              _scoreRow("Conduct Score", prof['total_score'], 100), // Adjusted based on your schema
              _scoreRow("Academic Weight", prof['normalized_academic_score'], 100),

              const SizedBox(height: 16),

              // NAVIGATION ACTION
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.supabaseGreen.withOpacity(0.1),
                    foregroundColor: AppColors.supabaseGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    // FIX APPLIED HERE:
                    side: BorderSide(color: AppColors.supabaseGreen.withOpacity(0.2)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AppraisalDetailsScreen(
                          appraisalId: appraisalId,
                          termInfo: termLabel,
                        ),
                      ),
                    );
                  },
                  child: const Text("VIEW FULL DETAILED REPORT",
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(text, style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
    );
  }

  Widget _scoreRow(String label, dynamic score, int max) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          Text("${score ?? 0} / $max", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
        ],
      ),
    );
  }
}