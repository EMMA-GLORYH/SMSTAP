import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class AdminEditAppraisalScreen extends StatefulWidget {
  final Map<String, dynamic> appraisal;
  const AdminEditAppraisalScreen({super.key, required this.appraisal});

  @override
  State<AdminEditAppraisalScreen> createState() => _AdminEditAppraisalScreenState();
}

class _AdminEditAppraisalScreenState extends State<AdminEditAppraisalScreen> {
  final _supabase = Supabase.instance.client;

  bool _isSaving = false;
  bool _isLoadingSubjects = true;
  bool _isConfirmed = false;

  // Sections 2-5 (Exactly matching ScoringFormScreen)
  Map<String, int> _scores = {};

  // Section 1 (Per-Subject Criteria matching ScoringFormScreen)
  Map<String, Map<String, dynamic>> _subjectBreakdowns = {};

  late TextEditingController _strengthsController;
  late TextEditingController _improvementsController;

  @override
  void initState() {
    super.initState();
    _isConfirmed = widget.appraisal['admin_confirmed'] ?? false;
    _initData();
  }

  Future<void> _initData() async {
    // 1. Initialize Scores from Parent Table
    _scores = {
      'attendance_score': _toInt(widget.appraisal['attendance_score']),
      'punctuality_score': _toInt(widget.appraisal['punctuality_score']),
      'english_usage_score': _toInt(widget.appraisal['english_usage_score']),
      'orderliness_score': _toInt(widget.appraisal['orderliness_score']),
      'cleanliness_score': _toInt(widget.appraisal['cleanliness_score']),
      'bus_assistance_score': _toInt(widget.appraisal['bus_assistance_score']),
      'safety_comfort_score': _toInt(widget.appraisal['safety_comfort_score']),
      'sports_clubs_score': _toInt(widget.appraisal['sports_clubs_score']),
      'cultural_involvement_score': _toInt(widget.appraisal['cultural_involvement_score']),
      'event_support_score': _toInt(widget.appraisal['event_support_score']),
      'fee_followup_score': _toInt(widget.appraisal['fee_followup_score']),
      'policy_support_score': _toInt(widget.appraisal['policy_support_score']),
    };

    _strengthsController = TextEditingController(text: widget.appraisal['strengths_observed'] ?? "");
    _improvementsController = TextEditingController(text: widget.appraisal['areas_for_improvement'] ?? "");

    // 2. Fetch Relational Subject Data
    try {
      final data = await _supabase
          .from('subject_appraisals')
          .select('*, subjects(subject_name)')
          .eq('appraisal_id', widget.appraisal['id']);

      for (var row in data) {
        _subjectBreakdowns[row['subject_id'].toString()] = {
          'name': row['subjects']['subject_name'],
          'notes': _toInt(row['lesson_notes_score']),
          'homework': _toInt(row['homework_score']),
          'exercise': _toInt(row['class_exercises_score']),
          'marking': _toInt(row['marking_quality_score']),
          'correction': _toInt(row['corrections_score']),
          'row_id': row['id'],
        };
      }
    } catch (e) {
      debugPrint("Subject Load Error: $e");
    } finally {
      if (mounted) setState(() => _isLoadingSubjects = false);
    }
  }

  int _toInt(dynamic value) => (value is int) ? value : int.tryParse(value?.toString() ?? '0') ?? 0;

  // --- MATHEMATICAL RE-CALCULATION (MIRRORING DEPT FORM) ---
  int get _normalizedAcademicScore {
    if (_subjectBreakdowns.isEmpty) return 0;
    double totalAllSubjects = 0;
    _subjectBreakdowns.forEach((_, data) {
      totalAllSubjects += (data['notes'] + data['homework'] + data['exercise'] + data['marking'] + data['correction']);
    });
    return (totalAllSubjects / _subjectBreakdowns.length).round();
  }

  int get _calculatedTotal => _normalizedAcademicScore + _scores.values.fold(0, (sum, val) => sum + val);

  void _unlockForEditing() {
    setState(() => _isConfirmed = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Audit Unlocked for Editing"), backgroundColor: Colors.orange),
    );
  }

  Future<void> _finalizeAppraisal() async {
    setState(() => _isSaving = true);
    await Future.delayed(const Duration(seconds: 4)); // Professional Audit Delay

    try {
      // 1. Update Parent Record
      await _supabase.from('appraisals').update({
        ..._scores,
        'normalized_academic_score': _normalizedAcademicScore,
        'total_score': _calculatedTotal,
        'strengths_observed': _strengthsController.text.trim(),
        'areas_for_improvement': _improvementsController.text.trim(),
        'admin_confirmed': true,
      }).eq('id', widget.appraisal['id']);

      // 2. Update Child Subject Records
      for (var subId in _subjectBreakdowns.keys) {
        final sub = _subjectBreakdowns[subId]!;
        await _supabase.from('subject_appraisals').update({
          'lesson_notes_score': sub['notes'],
          'homework_score': sub['homework'],
          'class_exercises_score': sub['exercise'],
          'marking_quality_score': sub['marking'],
          'corrections_score': sub['correction'],
        }).eq('id', sub['row_id']);
      }

      if (mounted) {
        setState(() { _isSaving = false; _isConfirmed = true; });
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showSnack("Sync Error: $e", Colors.redAccent);
      }
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingSubjects) {
      return const Scaffold(backgroundColor: AppColors.supabaseBlack, body: Center(child: SpinKitPulse(color: AppColors.supabaseGreen)));
    }

    final teacher = widget.appraisal['teacher'] ?? {};
    final String fullName = teacher['full_name'] ?? "Staff Member";

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: _buildAppBar(fullName, teacher['department']),
      body: Stack(
        children: [
          AbsorbPointer(
            absorbing: _isConfirmed || _isSaving,
            child: Opacity(
              opacity: _isConfirmed ? 0.6 : 1.0,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryHeader(),
                  const SizedBox(height: 24),

                  // SECTION 1: ACADEMIC (WITH ALL 5 CRITERIA)
                  _buildSection("Academic Prep", Icons.auto_stories_outlined, [
                    ..._subjectBreakdowns.keys.map((subId) => _buildSubjectEditor(subId)),
                  ]),

                  // SECTION 2: CONDUCT
                  _buildSection("Conduct & Punctuality", Icons.badge_outlined, [
                    _slider("Attendance", 'attendance_score', 5),
                    _slider("Punctuality", 'punctuality_score', 5),
                    _slider("English Usage", 'english_usage_score', 7),
                    _slider("Orderliness", 'orderliness_score', 8),
                  ]),

                  // SECTION 3: ENVIRONMENT
                  _buildSection("Environment & Welfare", Icons.volunteer_activism_outlined, [
                    _slider("Cleanliness", 'cleanliness_score', 7),
                    _slider("Bus Assistance", 'bus_assistance_score', 7),
                    _slider("Safety & Comfort", 'safety_comfort_score', 6),
                  ]),

                  // SECTION 4: ENGAGEMENT
                  _buildSection("Co-Curricular Engagement", Icons.emoji_events_outlined, [
                    _slider("Sports/Clubs", 'sports_clubs_score', 5),
                    _slider("Cultural Involvement", 'cultural_involvement_score', 5),
                    _slider("Event Support", 'event_support_score', 5),
                  ]),

                  // SECTION 5: ADMINISTRATION
                  _buildSection("Administration & Policy", Icons.admin_panel_settings_outlined, [
                    _slider("Fee Follow-up", 'fee_followup_score', 5),
                    _slider("Policy Support", 'policy_support_score', 5),
                  ]),

                  const SizedBox(height: 20),
                  _buildNoteBox("Strengths Observed", _strengthsController),
                  const SizedBox(height: 16),
                  _buildNoteBox("Areas for Improvement", _improvementsController),
                  const SizedBox(height: 140),
                ],
              ),
            ),
          ),
          if (_isSaving) AppLoadingOverlay(message: "FINALIZING SYSTEM AUDIT..."),
        ],
      ),
      bottomSheet: _buildBottomAction(),
    );
  }

  Widget _buildSubjectEditor(String subId) {
    final sub = _subjectBreakdowns[subId]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: ExpansionTile(
        title: Text(sub['name'].toString().toUpperCase(),
            style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _subSlider(subId, "Lesson Notes", 'notes', 10),
          _subSlider(subId, "Homework Tracking", 'homework', 5),
          _subSlider(subId, "Class Exercises", 'exercise', 5),
          _subSlider(subId, "Marking Quality", 'marking', 5),
          _subSlider(subId, "Corrections", 'correction', 5),
        ],
      ),
    );
  }

  Widget _subSlider(String subId, String label, String key, int max) {
    int val = _subjectBreakdowns[subId]![key];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
          Text("$val/$max", style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ]),
        Slider(
          value: val.toDouble(),
          max: max.toDouble(),
          divisions: max,
          activeColor: AppColors.supabaseGreen,
          inactiveColor: Colors.white10,
          onChanged: (v) => setState(() => _subjectBreakdowns[subId]![key] = v.toInt()),
        ),
      ]),
    );
  }

  PreferredSizeWidget _buildAppBar(String name, String? dept) {
    return AppBar(
      backgroundColor: AppColors.supabaseDark,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
        Text(dept?.toUpperCase() ?? "FACULTY", style: const TextStyle(fontSize: 9, color: Colors.white38, fontWeight: FontWeight.bold)),
      ]),
      actions: [
        if (_isConfirmed)
          TextButton.icon(
            onPressed: _unlockForEditing,
            icon: const Icon(Icons.edit_note, color: Colors.orange, size: 20),
            label: const Text("ADJUST", style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
          )
      ],
    );
  }

  Widget _buildSummaryHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("CURRENT PERFORMANCE INDEX", style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
            const SizedBox(height: 4),
            Text("${_calculatedTotal}%", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
          ]),
          const Icon(Icons.analytics_outlined, color: AppColors.supabaseGreen, size: 40),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: AppColors.supabaseDark.withOpacity(0.4), borderRadius: BorderRadius.circular(20)),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColors.supabaseGreen, size: 20),
        title: Text(title.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: children,
      ),
    );
  }

  Widget _slider(String label, String key, int max) {
    int val = _scores[key] ?? 0;
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        Text("$val/$max", style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
      ]),
      Slider(
        value: val.toDouble(),
        max: max.toDouble(),
        divisions: max,
        activeColor: AppColors.supabaseGreen,
        inactiveColor: Colors.white10,
        onChanged: (v) => setState(() => _scores[key] = v.toInt()),
      ),
    ]);
  }

  Widget _buildNoteBox(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      maxLines: 3,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label.toUpperCase(),
        labelStyle: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold),
        filled: true,
        fillColor: AppColors.supabaseDark,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
      color: AppColors.supabaseBlack,
      child: ElevatedButton(
        onPressed: _isConfirmed || _isSaving ? null : _finalizeAppraisal,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.supabaseGreen,
          disabledBackgroundColor: Colors.white10,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: Text(
          _isConfirmed ? "VERIFIED & LOCKED" : "UPDATE & SYNC AUDIT",
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, letterSpacing: 1.2),
        ),
      ),
    );
  }
}

class AppLoadingOverlay extends StatelessWidget {
  final String message;
  const AppLoadingOverlay({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.92),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpinKitPulse(color: AppColors.supabaseGreen, size: 80.0),
            const SizedBox(height: 30),
            Text(message, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
          ],
        ),
      ),
    );
  }
}