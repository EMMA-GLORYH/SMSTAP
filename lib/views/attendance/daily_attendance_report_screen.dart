import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';

class DailyAttendanceReportScreen extends StatefulWidget {
  const DailyAttendanceReportScreen({super.key});

  @override
  State<DailyAttendanceReportScreen> createState() => _DailyAttendanceReportScreenState();
}

class _DailyAttendanceReportScreenState extends State<DailyAttendanceReportScreen> {
  final _supabase = Supabase.instance.client;

  // Maps status to UI attributes
  Map<String, dynamic> _getStatusConfig(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return {'color': AppColors.supabaseGreen, 'label': 'PRESENT'};
      case 'late':
        return {'color': Colors.amber, 'label': 'LATE'};
      default:
        return {'color': Colors.redAccent, 'label': 'OFF-SITE'};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("DAILY ATTENDANCE MONITOR",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase
            .from('attendance_logs')
            .stream(primaryKey: ['id'])
            .eq('created_at', DateTime.now().toIso8601String().split('T')[0])
            .order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.supabaseGreen));
          final logs = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final config = _getStatusConfig(log['status']);

              return Card(
                color: AppColors.supabaseDark,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: config['color'], radius: 6),
                  title: Text(log['user_id'], style: const TextStyle(color: Colors.white, fontSize: 13)), // Replace with join query for username
                  subtitle: Text(log['topic_taught'] ?? "No topic specified", style: const TextStyle(color: Colors.white38, fontSize: 10)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: config['color'].withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(config['label'], style: TextStyle(color: config['color'], fontSize: 9, fontWeight: FontWeight.bold)),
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