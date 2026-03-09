class AppraisalModel {
  final String id;
  final String teacherId;
  final String appraiserId;
  final String academicYear;
  final String term;

  // Section Scores
  final Map<String, int> academicPrepScores;   // Max 30
  final Map<String, int> conductScores;        // Max 25
  final Map<String, int> welfareScores;        // Max 20
  final Map<String, int> coCurricularScores;   // Max 15
  final Map<String, int> adminSupportScores;   // Max 10

  final int totalScore;
  final String? strengths;
  final String? areasForImprovement;
  final bool adminConfirmed;

  AppraisalModel({
    required this.id,
    required this.teacherId,
    required this.appraiserId,
    required this.academicYear,
    required this.term,
    required this.academicPrepScores,
    required this.conductScores,
    required this.welfareScores,
    required this.coCurricularScores,
    required this.adminSupportScores,
    required this.totalScore,
    this.strengths,
    this.areasForImprovement,
    required this.adminConfirmed,
  });

  // Factory to create model from Supabase JSON response
  factory AppraisalModel.fromMap(Map<String, dynamic> map) {
    return AppraisalModel(
      id: map['id'],
      teacherId: map['teacher_id'],
      appraiserId: map['appraiser_id'],
      academicYear: map['academic_year'],
      term: map['term'],
      academicPrepScores: Map<String, int>.from(map['academic_prep_scores']),
      conductScores: Map<String, int>.from(map['conduct_scores']),
      welfareScores: Map<String, int>.from(map['welfare_scores']),
      coCurricularScores: Map<String, int>.from(map['co_curricular_scores']),
      adminSupportScores: Map<String, int>.from(map['admin_support_scores']),
      totalScore: map['total_score'],
      strengths: map['strengths'],
      areasForImprovement: map['areas_for_improvement'],
      adminConfirmed: map['admin_confirmed'] ?? false,
    );
  }

  // Method to send back to Supabase
  Map<String, dynamic> toMap() {
    return {
      'teacher_id': teacherId,
      'appraiser_id': appraiserId,
      'academic_year': academicYear,
      'term': term,
      'academic_prep_scores': academicPrepScores,
      'conduct_scores': conductScores,
      'welfare_scores': welfareScores,
      'co_curricular_scores': coCurricularScores,
      'admin_support_scores': adminSupportScores,
      'total_score': totalScore,
      'strengths': strengths,
      'areas_for_improvement': areasForImprovement,
      'admin_confirmed': adminConfirmed,
    };
  }
}