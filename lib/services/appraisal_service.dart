import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/appraisal_model.dart';

class AppraisalService {
  final _supabase = Supabase.instance.client;

  // 1. Logic to calculate total from the Map values
  int calculateTotal(AppraisalModel appraisal) {
    int total = 0;

    // Summing up each section professionally
    total += appraisal.academicPrepScores.values.fold(0, (sum, item) => sum + item);
    total += appraisal.conductScores.values.fold(0, (sum, item) => sum + item);
    total += appraisal.welfareScores.values.fold(0, (sum, item) => sum + item);
    total += appraisal.coCurricularScores.values.fold(0, (sum, item) => sum + item);
    total += appraisal.adminSupportScores.values.fold(0, (sum, item) => sum + item);

    return total;
  }

  // 2. Professional Submission Logic
  Future<void> submitAppraisal(AppraisalModel appraisal) async {
    // We calculate the final score here to ensure integrity
    final finalScore = calculateTotal(appraisal);

    final dataToSave = appraisal.toMap();
    dataToSave['total_score'] = finalScore; // Injecting the calculated total

    try {
      await _supabase.from('appraisals').insert(dataToSave);
    } catch (e) {
      throw Exception('Database Error: Could not save appraisal. $e');
    }
  }

  // 3. Performance Rating Logic (Per your PDF requirements)
  String getPerformanceRating(int score) {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Very Good';
    if (score >= 60) return 'Good';
    if (score >= 50) return 'Fair';
    return 'Needs Improvement';
  }

  // 4. Fetching methods for Admin and Teachers
  Future<List<AppraisalModel>> getTeacherHistory(String teacherId) async {
    final response = await _supabase
        .from('appraisals')
        .select()
        .eq('teacher_id', teacherId)
        .order('created_at', ascending: false);
    return (response as List).map((json) => AppraisalModel.fromMap(json)).toList();
  }
}