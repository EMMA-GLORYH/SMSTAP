import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import 'scoring_form_screen.dart';

class AppraisalListScreen extends StatelessWidget {
  final String department;
  const AppraisalListScreen({super.key, required this.department});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: Text("$department Teachers"),
        backgroundColor: AppColors.supabaseDark,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        // 1. Only filter by Department in the stream (Supabase limitation)
        stream: supabase
            .from('profiles')
            .stream(primaryKey: ['id'])
            .eq('department', department),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          // 2. Filter the remaining conditions (Active & Not Dept Head) locally in Dart
          final teachers = snapshot.data!.where((user) =>
          user['is_active'] == true &&
              user['is_dept_head'] == false
          ).toList();

          if (teachers.isEmpty) {
            return const Center(child: Text("No teachers found in this department.", style: TextStyle(color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: teachers.length,
            itemBuilder: (context, index) {
              final teacher = teachers[index];
              return Card(
                color: AppColors.supabaseDark,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.supabaseBlack,
                    child: Text(teacher['full_name'][0], style: const TextStyle(color: AppColors.supabaseGreen)),
                  ),
                  title: Text(teacher['full_name'], style: const TextStyle(color: Colors.white)),
                  subtitle: Text("Staff ID: ${teacher['staff_id']}", style: const TextStyle(color: Colors.grey)),
                  trailing: const Icon(Icons.rate_review_outlined, color: AppColors.supabaseGreen),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => ScoringFormScreen(teacher: teacher)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}