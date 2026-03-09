import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart'; // Custom Spankle
import '../../core/constants.dart';

class SubjectAssignmentScreen extends StatefulWidget {
  const SubjectAssignmentScreen({super.key});

  @override
  State<SubjectAssignmentScreen> createState() => _SubjectAssignmentScreenState();
}

class _SubjectAssignmentScreenState extends State<SubjectAssignmentScreen> {
  final _supabase = Supabase.instance.client;
  bool _isInitialLoading = true;
  bool _isProcessing = false;
  String? _expandedTeacherId;

  @override
  void initState() {
    super.initState();
    _startSpankleAudit();
  }

  // --- CUSTOM SPANKLE INITIAL LOADING ---
  Future<void> _startSpankleAudit() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _isInitialLoading = false);
  }

  // --- DATABASE ACTIONS ---
  Future<void> _assignTeacher(String teacherId, String classId, String subjectId) async {
    setState(() => _isProcessing = true);
    try {
      final session = await _supabase.from('academic_sessions').select('id').eq('is_active', true).maybeSingle();
      if (session == null) throw Exception("No active session found.");

      await _supabase.from('subject_assignments').insert({
        'teacher_id': teacherId,
        'class_id': classId,
        'subject_id': subjectId,
        'academic_session_id': session['id'],
      });
      _showStatusSnackBar("Link Established", AppColors.supabaseGreen);
    } on PostgrestException catch (e) {
      _showStatusSnackBar(e.message, Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _unassignSubject(String assignmentId) async {
    setState(() => _isProcessing = true);
    try {
      await _supabase.from('subject_assignments').delete().eq('id', assignmentId);
      _showStatusSnackBar("Subject Unlinked", Colors.orangeAccent);
    } catch (e) {
      _showStatusSnackBar("Error: $e", Colors.redAccent);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showStatusSnackBar(String message, Color color) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900)),
        backgroundColor: color, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // --- MAIN SPANKLE ENTRY ---
    if (_isInitialLoading) {
      return Scaffold(
        backgroundColor: AppColors.supabaseBlack,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SpinKitPulse(color: AppColors.supabaseGreen, size: 90), // Spankle
              const SizedBox(height: 30),
              Text("AUDITING LOAD HIERARCHY...",
                  style: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 4)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("ACADEMIC LOAD DISTRIBUTION",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        centerTitle: true,
        // --- HORIZONTAL PROCESSING INDICATOR ---
        bottom: _isProcessing
            ? const PreferredSize(
            preferredSize: Size.fromHeight(2),
            child: LinearProgressIndicator(color: AppColors.supabaseGreen, backgroundColor: Colors.transparent, minHeight: 2))
            : null,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('profiles').stream(primaryKey: ['id']).eq('is_active', true).order('full_name'),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1);
          final teachers = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: teachers.length,
            itemBuilder: (context, index) {
              final teacher = teachers[index];
              final isExpanded = _expandedTeacherId == teacher['id'];
              return Column(
                children: [
                  _buildTeacherCard(teacher, isExpanded),
                  if (isExpanded) _buildLargeSubjectGrid(teacher['id']),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTeacherCard(Map<String, dynamic> teacher, bool isExpanded) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: isExpanded ? AppColors.supabaseGreen.withOpacity(0.04) : AppColors.supabaseDark,
        borderRadius: isExpanded ? const BorderRadius.vertical(top: Radius.circular(20)) : BorderRadius.circular(20),
        border: Border.all(color: isExpanded ? AppColors.supabaseGreen.withOpacity(0.2) : Colors.white.withOpacity(0.02)),
      ),
      child: ListTile(
        onTap: () => setState(() => _expandedTeacherId = isExpanded ? null : teacher['id']),
        leading: CircleAvatar(
          backgroundColor: AppColors.supabaseBlack,
          child: Text(teacher['full_name'][0], style: const TextStyle(color: AppColors.supabaseGreen, fontWeight: FontWeight.bold)),
        ),
        title: Text(teacher['full_name'].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
        subtitle: Text(teacher['department'] ?? "ACADEMIC STAFF", style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.bold)),
        trailing: Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_right_rounded, color: Colors.white10),
      ),
    );
  }

  Widget _buildLargeSubjectGrid(String teacherId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('subject_assignments').stream(primaryKey: ['id']).eq('teacher_id', teacherId),
      builder: (context, snapshot) {
        // --- HORIZONTAL LOADING AWAITING SUBJECTS ---
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 60, width: double.infinity, color: AppColors.supabaseDark.withOpacity(0.3),
            child: const Center(child: LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1, backgroundColor: Colors.transparent)),
          );
        }

        final data = snapshot.data ?? [];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.supabaseDark.withOpacity(0.3),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
          ),
          child: Column(
            children: [
              if (data.isEmpty)
                const Padding(padding: EdgeInsets.all(10), child: Text("NO LOAD ASSIGNED", style: TextStyle(color: Colors.white10, fontSize: 8, fontWeight: FontWeight.w900)))
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.5
                  ),
                  itemCount: data.length,
                  itemBuilder: (context, i) => _BentoSubjectCard(
                    assignment: data[i],
                    onDelete: () => _unassignSubject(data[i]['id'].toString()),
                  ),
                ),
              const SizedBox(height: 12),
              _addLoadButton(teacherId),
            ],
          ),
        );
      },
    );
  }

  Widget _addLoadButton(String tId) => GestureDetector(
    onTap: () => _showAssignmentSheet(tId),
    child: Container(
      width: double.infinity, height: 40,
      decoration: BoxDecoration(border: Border.all(color: AppColors.supabaseGreen.withOpacity(0.3), style: BorderStyle.solid), borderRadius: BorderRadius.circular(10)),
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.add_link_rounded, color: AppColors.supabaseGreen, size: 14), SizedBox(width: 8),
        Text("ASSIGN NEW SUBJECT", style: TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.w900)),
      ]),
    ),
  );

  // --- FILTERED MODAL ---
  void _showAssignmentSheet(String teacherId) {
    String? cId; String? sId;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: AppColors.supabaseDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => StatefulBuilder(builder: (context, setModalState) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("ESTABLISH NEW ASSIGNMENT", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
          const SizedBox(height: 25),
          _dropdown("SELECT CLASS", 'classes', 'class_name', (v) => setModalState(() { cId = v; sId = null; })),
          const SizedBox(height: 15),
          if (cId != null)
            FutureBuilder<List<dynamic>>(
              future: _supabase.rpc('get_unassigned_subjects', params: {'target_class_id': cId}),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const LinearProgressIndicator(color: AppColors.supabaseGreen, minHeight: 1);
                final subjects = snapshot.data!;
                return DropdownButtonFormField<String>(
                  dropdownColor: AppColors.supabaseDark, style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: _inputDeco("AVAILABLE SUBJECTS"),
                  items: subjects.map((s) => DropdownMenuItem(value: s['id'].toString(), child: Text(s['subject_name'].toString().toUpperCase()))).toList(),
                  onChanged: (v) => setModalState(() => sId = v),
                );
              },
            ),
          const SizedBox(height: 30),
          SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            onPressed: (cId != null && sId != null) ? () { Navigator.pop(context); _assignTeacher(teacherId, cId!, sId!); } : null,
            child: const Text("INITIALIZE LINK", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
          )),
          const SizedBox(height: 50),
        ]),
      )),
    );
  }

  Widget _dropdown(String label, String table, String field, Function(String?) onCh) => StreamBuilder<List<Map<String, dynamic>>>(
    stream: _supabase.from(table).stream(primaryKey: ['id']),
    builder: (context, snap) => DropdownButtonFormField<String>(
      dropdownColor: AppColors.supabaseDark, style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: _inputDeco(label),
      items: snap.data?.map((d) => DropdownMenuItem(value: d['id'].toString(), child: Text(d[field].toString().toUpperCase()))).toList(),
      onChanged: onCh,
    ),
  );

  InputDecoration _inputDeco(String l) => InputDecoration(labelText: l, labelStyle: const TextStyle(color: Colors.white24, fontSize: 10), filled: true, fillColor: Colors.black26, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none));
}

// --- BENTO SUBJECT CARD ---
class _BentoSubjectCard extends StatelessWidget {
  final Map<String, dynamic> assignment;
  final VoidCallback onDelete;
  const _BentoSubjectCard({required this.assignment, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    return FutureBuilder(
      future: Future.wait([
        supabase.from('classes').select('class_name').eq('id', assignment['class_id']).single(),
        supabase.from('subjects').select('subject_name').eq('id', assignment['subject_id']).single(),
      ]),
      builder: (context, AsyncSnapshot<List<dynamic>> snap) {
        if (!snap.hasData) return Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(15)));
        final cls = snap.data![0]['class_name'];
        final sub = snap.data![1]['subject_name'];

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.supabaseBlack, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Icon(Icons.school, color: AppColors.supabaseGreen, size: 14),
                GestureDetector(onTap: onDelete, child: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 14)),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(sub.toString().toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10, height: 1.1), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(cls.toString(), style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.bold)),
              ]),
            ],
          ),
        );
      },
    );
  }
}