import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class ScoringFormScreen extends StatefulWidget {
  final Map<String, dynamic> teacher;
  const ScoringFormScreen({super.key, required this.teacher});

  @override
  State<ScoringFormScreen> createState() => _ScoringFormScreenState();
}

class _ScoringFormScreenState extends State<ScoringFormScreen> {
  final _supabase = Supabase.instance.client;
  final PageController _pageController = PageController();

  // --- STATE ---
  int _currentStep = 0;
  bool _isSaving = false;
  String _loadingMessage = "Initializing Audit...";
  bool _isLoadingData = true;

  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _assignedSubjects = [];
  String? _selectedSessionId;

  // Non-Academic Scores (Sections 2-5)
  final Map<String, int> _scores = {
    'attendance_score': 0, 'punctuality_score': 0, 'english_usage_score': 0,
    'orderliness_score': 0, 'cleanliness_score': 0, 'bus_assistance_score': 0,
    'safety_comfort_score': 0, 'sports_clubs_score': 0, 'cultural_involvement_score': 0,
    'event_support_score': 0, 'fee_followup_score': 0, 'policy_support_score': 0,
  };

  // Professional Nested Map: { "subject_id": { "criteria_key": score } }
  final Map<String, Map<String, int>> _subjectCriteriaScores = {};

  final _strengthsController = TextEditingController();
  final _improvementsController = TextEditingController();

  // --- MATHEMATICAL NORMALIZATION ---
  int get _normalizedAcademicScore {
    if (_subjectCriteriaScores.isEmpty) return 0;

    double totalAllSubjects = 0;
    _subjectCriteriaScores.forEach((subId, criteriaMap) {
      double subTotal = criteriaMap.values.fold(0, (sum, val) => sum + val).toDouble();
      totalAllSubjects += subTotal;
    });

    // Average across all subjects to get a normalized score out of 30
    return (totalAllSubjects / _subjectCriteriaScores.length).round();
  }

  int get _calculatedTotal => _normalizedAcademicScore + _scores.values.fold(0, (sum, val) => sum + val);

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      final sessionData = await _supabase.from('academic_sessions').select().order('created_at', ascending: false);
      final subjectData = await _supabase
          .from('subject_assignments')
          .select('subject_id, subjects(subject_name)')
          .eq('teacher_id', widget.teacher['id']);

      if (mounted) {
        setState(() {
          _sessions = List<Map<String, dynamic>>.from(sessionData);
          _assignedSubjects = List<Map<String, dynamic>>.from(subjectData);

          for (var sub in _assignedSubjects) {
            _subjectCriteriaScores[sub['subject_id'].toString()] = {
              'notes': 0, 'homework': 0, 'exercise': 0, 'marking': 0, 'correction': 0
            };
          }

          if (_sessions.isNotEmpty) {
            final active = _sessions.firstWhere((s) => s['is_active'] == true, orElse: () => _sessions.first);
            _selectedSessionId = active['id'].toString();
          }
          _isLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  // --- RELATIONAL PROCESS SUBMISSION ---
  Future<void> _processSubmission() async {
    setState(() {
      _isSaving = true;
      _loadingMessage = "VERIFYING CREDENTIALS...";
    });

    try {
      final session = _sessions.firstWhere((s) => s['id'].toString() == _selectedSessionId);

      // 1. Insert Master Appraisal
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() => _loadingMessage = "POSTING MASTER AUDIT...");

      final parentResponse = await _supabase.from('appraisals').insert({
        'teacher_id': widget.teacher['id'],
        'appraiser_id': _supabase.auth.currentUser?.id,
        'academic_year': session['academic_year'],
        'term': session['term'],
        'total_score': _calculatedTotal,
        'normalized_academic_score': _normalizedAcademicScore,
        ..._scores,
        'strengths_observed': _strengthsController.text.trim(),
        'areas_for_improvement': _improvementsController.text.trim(),
        'admin_confirmed': false,
      }).select().single();

      final String appraisalId = parentResponse['id'].toString();

      // 2. Prepare Subject Breakdowns
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() => _loadingMessage = "COMPILING SUBJECT METRICS...");

      List<Map<String, dynamic>> subjectRecords = [];
      _subjectCriteriaScores.forEach((subId, criteria) {
        subjectRecords.add({
          'appraisal_id': appraisalId,
          'subject_id': subId,
          'lesson_notes_score': criteria['notes'],
          'homework_score': criteria['homework'],
          'class_exercises_score': criteria['exercise'],
          'marking_quality_score': criteria['marking'],
          'corrections_score': criteria['correction'],
        });
      });

      // 3. Batch Insert Subjects
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() => _loadingMessage = "SYNCING RELATIONAL DATA...");
      await _supabase.from('subject_appraisals').insert(subjectRecords);

      // 4. Finalizing
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() => _loadingMessage = "AUDIT FINALIZED SUCCESSFULLY");
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isSaving = false);
      _showSnack("Database Error: $e", Colors.redAccent);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return const Scaffold(backgroundColor: AppColors.supabaseBlack, body: Center(child: SpinKitPulse(color: AppColors.supabaseGreen, size: 50)));
    }

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (i) => setState(() => _currentStep = i),
            children: [
              _buildDetailedAcademicStep(),
              _buildStep("Conduct", "Attendance & Punctuality", [
                _slider("Attendance", 'attendance_score', 5),
                _slider("Punctuality", 'punctuality_score', 5),
                _slider("English Usage", 'english_usage_score', 7),
                _slider("Orderliness", 'orderliness_score', 8),
              ]),
              _buildStep("Environment", "Welfare & Cleanliness", [
                _slider("Cleanliness", 'cleanliness_score', 7),
                _slider("Bus Assistance", 'bus_assistance_score', 7),
                _slider("Safety & Comfort", 'safety_comfort_score', 6),
              ]),
              _buildStep("Engagement", "Co-Curricular Activities", [
                _slider("Sports/Clubs", 'sports_clubs_score', 5),
                _slider("Cultural Involvement", 'cultural_involvement_score', 5),
                _slider("Event Support", 'event_support_score', 5),
              ]),
              _buildStep("Administration", "Policies & Logistics", [
                _slider("Fee Follow-up", 'fee_followup_score', 5),
                _slider("Policy Support", 'policy_support_score', 5),
              ]),
              _buildSummaryStep(),
            ],
          ),
          if (_isSaving) AppLoadingOverlay(message: _loadingMessage),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- ACADEMIC UI WITH PER-SUBJECT CRITERIA ---
  Widget _buildDetailedAcademicStep() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text("ACADEMIC PREP", style: TextStyle(color: AppColors.supabaseGreen, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        const SizedBox(height: 4),
        const Text("Subject Specific Audit", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 25),

        ..._assignedSubjects.map((sub) {
          final subId = sub['subject_id'].toString();
          final subName = sub['subjects']['subject_name'] ?? "Subject";

          return Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: AppColors.supabaseDark.withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: ExpansionTile(
              initiallyExpanded: _assignedSubjects.length == 1,
              iconColor: AppColors.supabaseGreen,
              collapsedIconColor: Colors.white24,
              shape: const RoundedRectangleBorder(side: BorderSide.none),
              title: Text(subName.toUpperCase(), style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                _subCriteriaSlider(subId, "Lesson Notes", 'notes', 10),
                _subCriteriaSlider(subId, "Homework Tracking", 'homework', 5),
                _subCriteriaSlider(subId, "Class Exercises", 'exercise', 5),
                _subCriteriaSlider(subId, "Marking Quality", 'marking', 5),
                _subCriteriaSlider(subId, "Corrections", 'correction', 5),
                const Divider(color: Colors.white10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "Normalized: ${_calculateSingleSubTotal(subId)}/30",
                    style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                )
              ],
            ),
          );
        }),
      ],
    );
  }

  int _calculateSingleSubTotal(String subId) {
    return _subjectCriteriaScores[subId]?.values.fold(0, (sum, val) => sum! + val) ?? 0;
  }

  Widget _subCriteriaSlider(String subId, String label, String criteriaKey, int max) {
    int currentVal = _subjectCriteriaScores[subId]?[criteriaKey] ?? 0;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            Text("$currentVal/$max", style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: currentVal.toDouble(),
          max: max.toDouble(),
          divisions: max,
          activeColor: AppColors.supabaseGreen,
          inactiveColor: Colors.white10,
          onChanged: (v) => setState(() => _subjectCriteriaScores[subId]![criteriaKey] = v.toInt()),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.supabaseDark,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.teacher['full_name']?.toUpperCase() ?? "STAFF", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
          Text("STEP ${_currentStep + 1} OF 6", style: const TextStyle(fontSize: 9, color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: LinearProgressIndicator(value: (_currentStep + 1) / 6, color: AppColors.supabaseGreen, backgroundColor: Colors.white10),
      ),
    );
  }

  Widget _buildStep(String title, String subtitle, List<Widget> items) {
    return ListView(padding: const EdgeInsets.all(24), children: [
      Text(title.toUpperCase(), style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 30),
      ...items,
    ]);
  }

  Widget _buildSummaryStep() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text("FINAL REVIEW", style: TextStyle(color: AppColors.supabaseGreen, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: AppColors.supabaseDark.withOpacity(0.5), borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              const Text("CUMULATIVE PERFORMANCE", style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text("$_calculatedTotal%", style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
        const SizedBox(height: 30),
        const Text("Academic Period", style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ..._sessions.map((s) => RadioListTile<String>(
          title: Text("${s['academic_year']} - ${s['term']}", style: const TextStyle(color: Colors.white, fontSize: 14)),
          value: s['id'].toString(),
          groupValue: _selectedSessionId,
          activeColor: AppColors.supabaseGreen,
          onChanged: (v) => setState(() => _selectedSessionId = v),
        )),
        const SizedBox(height: 20),
        _textField("Strengths Observed", _strengthsController),
        const SizedBox(height: 15),
        _textField("Areas for Improvement", _improvementsController),
      ],
    );
  }

  Widget _slider(String label, String key, int max) {
    final val = _scores[key] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              Text("$val/$max", style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
            ],
          ),
          Slider(
            value: val.toDouble(),
            max: max.toDouble(),
            divisions: max,
            activeColor: AppColors.supabaseGreen,
            inactiveColor: Colors.white10,
            onChanged: (v) => setState(() => _scores[key] = v.toInt()),
          ),
        ],
      ),
    );
  }

  Widget _textField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      maxLines: 3,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white24, fontSize: 12),
        filled: true,
        fillColor: AppColors.supabaseDark.withOpacity(0.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
      color: AppColors.supabaseDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _currentStep > 0
              ? TextButton(onPressed: () => _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease), child: const Text("BACK", style: TextStyle(color: Colors.white38)))
              : const SizedBox(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.supabaseGreen,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _currentStep == 5 ? _processSubmission : () => _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease),
            child: Text(_currentStep == 5 ? "POST AUDIT" : "CONTINUE", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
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
            Text(message.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
          ],
        ),
      ),
    );
  }
}