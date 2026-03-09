import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class TeacherWorkloadScreen extends StatefulWidget {
  const TeacherWorkloadScreen({super.key});

  @override
  State<TeacherWorkloadScreen> createState() => _TeacherWorkloadScreenState();
}

class _TeacherWorkloadScreenState extends State<TeacherWorkloadScreen> {
  final _supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _workloadFuture;

  @override
  void initState() {
    super.initState();
    _workloadFuture = _fetchWorkload();
  }

  // PROFESSIONAL JOIN QUERY: Pulls everything in ONE request
  Future<List<Map<String, dynamic>>> _fetchWorkload() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _supabase
        .from('subject_assignments')
        .select('''
          id,
          subjects (subject_name),
          classes (class_name, department)
        ''')
        .eq('teacher_id', userId);

    return List<Map<String, dynamic>>.from(response);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("MY ASSIGNED LOAD",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.supabaseGreen),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _workloadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: SpinKitPulse(color: AppColors.supabaseGreen, size: 40));
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          final assignments = snapshot.data ?? [];
          if (assignments.isEmpty) return _buildEmptyState();

          return RefreshIndicator(
            onRefresh: () async => setState(() { _workloadFuture = _fetchWorkload(); }),
            color: AppColors.supabaseGreen,
            backgroundColor: AppColors.supabaseDark,
            child: ListView.builder(
              padding: const EdgeInsets.all(24),
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              itemCount: assignments.length,
              itemBuilder: (context, index) => _buildWorkloadCard(assignments[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWorkloadCard(Map<String, dynamic> data) {
    // Extracting nested data safely
    final subject = data['subjects']?['subject_name'] ?? "Unknown Subject";
    final className = data['classes']?['class_name'] ?? "Unknown Class";
    final dept = data['classes']?['department'] ?? "GEN";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 4, color: AppColors.supabaseGreen)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  _buildDeptBadge(dept),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(subject.toString().toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.school_rounded, color: AppColors.supabaseGreen, size: 12),
                            const SizedBox(width: 8),
                            Text("CLASS: $className",
                                style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeptBadge(String dept) {
    return Container(
      height: 48, width: 48,
      decoration: BoxDecoration(color: AppColors.supabaseBlack, borderRadius: BorderRadius.circular(14)),
      child: Center(
        child: Text(dept.substring(0, 1).toUpperCase(),
            style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.w900, fontSize: 18)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, color: Colors.white.withOpacity(0.05), size: 64),
          const SizedBox(height: 16),
          const Text("NO ASSIGNMENTS FOUND", style: TextStyle(color: Colors.white10, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text("SYNC ERROR: $error", textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
      ),
    );
  }
}