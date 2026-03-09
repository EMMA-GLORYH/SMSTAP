import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:intl/intl.dart';

import '../../services/auth_service.dart';
import '../../core/constants.dart';
import '../../models/profile_model.dart';
import '../../widgets/status_widgets.dart';
import 'workload_screen.dart';
import 'appraisal_history_screen.dart';
import 'teacher_profile_screen.dart';
import '../shared/developer_screen.dart';
import '../attendance/staff_attendance_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final _supabase = Supabase.instance.client;
  bool _isSyncing = true;
  bool _isOnline = true;
  bool _isActive = true;

  late StreamSubscription<List<ConnectivityResult>> _connectivitySub;
  StreamSubscription? _profileSubscription;

  @override
  void initState() {
    super.initState();
    _initializePortal();
  }

  void _initializePortal() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (mounted) {
        setState(() => _isOnline = results.isNotEmpty && results.first != ConnectivityResult.none);
      }
    });

    final user = _supabase.auth.currentUser;
    if (user != null) {
      _profileSubscription = _supabase
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', user.id)
          .listen((data) {
        if (data.isNotEmpty && mounted) {
          final profile = data.first;
          setState(() => _isActive = profile['is_active'] ?? false);

          if (!(profile['is_active'] ?? true)) {
            AuthService().signOut();
          }
        }
      });
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isSyncing = false);
    });
  }

  Future<Map<String, dynamic>> _fetchDashboardStats() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return {'score': 0, 'history': [], 'last_attendance': null, 'session': null};

    final latestAppraisal = await _supabase
        .from('appraisals')
        .select('total_score')
        .eq('teacher_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    final history = await _supabase
        .from('appraisals')
        .select('total_score, term')
        .eq('teacher_id', userId)
        .order('created_at', ascending: false)
        .limit(3);

    // FIX: Match PostgreSQL DATE format exactly (YYYY-MM-DD)
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final session = await _supabase
        .from('school_sessions')
        .select()
        .eq('session_date', today)
        .maybeSingle();

    final lastAttendance = await _supabase
        .from('attendance_logs')
        .select('created_at')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    return {
      'score': latestAppraisal?['total_score'] ?? 0,
      'history': history,
      'session': session,
      'last_attendance': lastAttendance?['created_at'],
    };
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.supabaseDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("TERMINATE SESSION?", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
        content: const Text("You are about to disconnect from the secure school node.", style: TextStyle(color: Colors.white38, fontSize: 10)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ABORT", style: TextStyle(color: Colors.white24, fontSize: 10))),
          ElevatedButton(onPressed: () { Navigator.pop(context); AuthService().signOut(); }, child: const Text("CONFIRM", style: TextStyle(color: Colors.redAccent, fontSize: 10))),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _connectivitySub.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isSyncing) return const Scaffold(backgroundColor: AppColors.supabaseBlack, body: AppLoadingOverlay(message: "ESTABLISHING SECURE SESSION..."));
    if (!_isActive) return _buildDeniedScreen();
    return Scaffold(backgroundColor: AppColors.supabaseBlack, drawer: _buildDrawer(), body: _buildDashboardContent());
  }

  Widget _buildDeniedScreen() {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.gpp_bad_rounded, color: Colors.redAccent, size: 60),
            const Text("ACCESS RESTRICTED", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            TextButton(onPressed: () => AuthService().signOut(), child: const Text("EXIT SESSION", style: TextStyle(color: AppColors.supabaseGreen)))
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardContent() {
    return FutureBuilder<ProfileModel?>(
      future: AuthService().getCurrentProfile(),
      builder: (context, profileSnap) {
        return FutureBuilder<Map<String, dynamic>>(
          future: _fetchDashboardStats(),
          builder: (context, statsSnap) {
            final name = profileSnap.data?.fullName ?? "TEACHER";
            final score = statsSnap.data?['score'] ?? 0;
            final history = statsSnap.data?['history'] ?? [];
            final lastAt = statsSnap.data?['last_attendance'];
            final session = statsSnap.data?['session'];

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverHeader(name),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildNetworkChip(),
                        const SizedBox(height: 30),
                        _buildStatGrid(score.toString()),
                        const SizedBox(height: 30),
                        _label("DAILY PROTOCOLS"),
                        const SizedBox(height: 16),
                        _buildAttendanceActionCard(lastAt, session),
                        const SizedBox(height: 40),
                        _label("PERFORMANCE ANALYTICS"),
                        const SizedBox(height: 20),
                        _buildAnalyticsCard(history),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                )
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAttendanceActionCard(String? lastAt, Map<String, dynamic>? session) {
    // FIX: Extracting your specific columns from public.school_sessions
    String sessionTitle = session?['title']?.toUpperCase() ?? "NO SESSION CONFIGURED";
    String startTime = session?['start_time'] ?? "--:--";
    int grace = session?['late_threshold_minutes'] ?? 0;

    String subtitle = session == null
        ? "Session data missing for today. Contact Admin."
        : "Target: $startTime (Grace: ${grace}m)";

    bool isMarkedToday = false;

    if (lastAt != null) {
      final DateTime dt = DateTime.parse(lastAt).toLocal();
      final DateTime now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        isMarkedToday = true;
        subtitle = "SYNCED TODAY AT ${DateFormat('HH:mm').format(dt)}";
      }
    }

    return GestureDetector(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const StaffAttendanceScreen())
      ).then((_) => setState(() {})),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.supabaseDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isMarkedToday ? AppColors.supabaseGreen.withOpacity(0.2) : Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMarkedToday ? AppColors.supabaseGreen.withOpacity(0.1) : Colors.white.withOpacity(0.03),
                shape: BoxShape.circle,
              ),
              child: Icon(
                  isMarkedToday ? Icons.verified_user_rounded : Icons.location_on_outlined,
                  color: isMarkedToday ? AppColors.supabaseGreen : Colors.white24,
                  size: 24
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sessionTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: isMarkedToday ? AppColors.supabaseGreen : Colors.white24, fontSize: 8, fontWeight: isMarkedToday ? FontWeight.bold : FontWeight.normal)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white10, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverHeader(String name) {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: AppColors.supabaseDark,
      leading: Builder(builder: (context) => IconButton(icon: const Icon(Icons.sort_rounded, color: AppColors.supabaseGreen), onPressed: () => Scaffold.of(context).openDrawer())),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TeacherProfileScreen())),
            child: const CircleAvatar(radius: 16, backgroundColor: AppColors.supabaseBlack, child: Icon(Icons.person_outline_rounded, size: 18, color: AppColors.supabaseGreen)),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(centerTitle: true, title: Text(name.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2))),
    );
  }

  Widget _buildNetworkChip() => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: _isOnline ? AppColors.supabaseGreen.withOpacity(0.05) : Colors.red.withOpacity(0.05), borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.circle, size: 8, color: _isOnline ? AppColors.supabaseGreen : Colors.red), const SizedBox(width: 8), Text(_isOnline ? "ENCRYPTED NODE" : "CONNECTION LOST", style: TextStyle(color: _isOnline ? AppColors.supabaseGreen : Colors.red, fontSize: 8, fontWeight: FontWeight.w900))]));
  Widget _buildStatGrid(String score) => Row(children: [_metricTile("LATEST PERFORMANCE", "$score%", Icons.analytics_outlined, AppColors.supabaseGreen), const SizedBox(width: 16), _metricTile("PORTAL STATUS", "ACTIVE", Icons.shield_moon_outlined, Colors.orangeAccent)]);
  Widget _metricTile(String label, String val, IconData icon, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color, size: 20), const SizedBox(height: 16), Text(label, style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900)), Text(val, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))])));
  Widget _buildAnalyticsCard(List<dynamic> history) => Container(padding: const EdgeInsets.all(30), decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(24)), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.end, children: history.isEmpty ? [const Text("WAITING FOR EVALUATION...", style: TextStyle(color: Colors.white10, fontSize: 8))] : history.map((e) => _buildBar(e['term'], (e['total_score'] ?? 0) / 100)).toList()), const Divider(color: Colors.white10, height: 40), const Text("Evaluation analytics are synchronized with HOD reports.", textAlign: TextAlign.center, style: TextStyle(color: Colors.white24, fontSize: 9))]));
  Widget _buildBar(String label, double pct) => Column(children: [Text("${(pct * 100).toInt()}%", style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 8, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Container(height: 100 * pct, width: 35, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, colors: [AppColors.supabaseGreen, AppColors.supabaseGreen.withOpacity(0.2)]), borderRadius: BorderRadius.circular(10))), const SizedBox(height: 12), Text(label.toUpperCase(), style: const TextStyle(color: Colors.white24, fontSize: 7, fontWeight: FontWeight.w900))]);
  Widget _buildDrawer() => Drawer(backgroundColor: AppColors.supabaseBlack, child: Column(children: [const DrawerHeader(child: Center(child: Icon(Icons.rocket_launch_rounded, color: AppColors.supabaseGreen, size: 40))), _drawerItem(Icons.grid_view_rounded, "DASHBOARD", () => Navigator.pop(context)), _drawerItem(Icons.location_on_outlined, "DAILY ATTENDANCE", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const StaffAttendanceScreen())); }), _drawerItem(Icons.history_edu_rounded, "PERFORMANCE HISTORY", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const AppraisalHistoryScreen())); }), _drawerItem(Icons.layers_outlined, "MY WORKLOAD", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const TeacherWorkloadScreen())); }), _drawerItem(Icons.terminal_rounded, "DEVELOPER NEXUS", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const DeveloperScreen())); }), const Spacer(), _drawerItem(Icons.logout_rounded, "TERMINATE SESSION", _showLogoutConfirmation, isDestructive: true), const SizedBox(height: 40)]));
  Widget _drawerItem(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) => ListTile(onTap: onTap, leading: Icon(icon, color: isDestructive ? Colors.redAccent : AppColors.supabaseGreen, size: 20), title: Text(title, style: TextStyle(color: isDestructive ? Colors.redAccent : Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)));
  Widget _label(String t) => Text(t, style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2));
}