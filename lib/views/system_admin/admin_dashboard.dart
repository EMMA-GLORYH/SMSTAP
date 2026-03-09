import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';

// Import modules
import '../../views/system_admin/staff_verification_screen.dart';
import '../../views/system_admin/staff_management_screen.dart';
import '../../views/system_admin/appraisal_analytics_hub.dart';
import '../../views/system_admin/academic_setup_screen.dart';
import '../../views/system_admin/subject_assignment_screen.dart';
import '../system_admin/admin_appraisal_view.dart';
import '../system_admin/academic_session_screen.dart';
// NEW ATTENDANCE MODULES
import '../system_admin/session_manager_screen.dart';
import '../attendance/daily_attendance_report_screen.dart';

//Developers view import
import '../shared/developer_screen.dart';

//Attendance Zone import
import '../attendance/attendance_zone_management_screen.dart';
import '../attendance/zone_overview_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _supabase = Supabase.instance.client;
  bool _isOnline = true;
  bool _isInitialLoading = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _handleInitialSync();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (mounted) {
        setState(() => _isOnline = results.any((r) => r != ConnectivityResult.none));
      }
    });
  }

  Future<void> _handleInitialSync() async {
    _checkInitialConnectivity();
    await Future.delayed(const Duration(seconds: 5));
    if (mounted) setState(() => _isInitialLoading = false);
  }

  Future<void> _checkInitialConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    if (mounted) {
      setState(() => _isOnline = results.any((r) => r != ConnectivityResult.none));
    }
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  void _navTo(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (c) => screen));
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) return _buildSyncingScreen();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('profiles').stream(primaryKey: ['id']),
      builder: (context, staffSnapshot) {
        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _supabase
              .from('appraisals')
              .stream(primaryKey: ['id'])
              .eq('admin_confirmed', false),
          builder: (context, appraisalSnapshot) {
            final staff = staffSnapshot.data ?? [];
            final unconfirmedCount = appraisalSnapshot.data?.length ?? 0;
            final unverifiedStaff = staff.where((u) => u['is_active'] == false).length;

            return Scaffold(
              backgroundColor: AppColors.supabaseBlack,
              appBar: AppBar(
                title: const Text("CONTROL CENTER",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                backgroundColor: AppColors.supabaseDark,
                elevation: 0,
                centerTitle: true,
              ),
              drawer: _buildDrawer(staff.length, unconfirmedCount),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildActiveSessionBanner(),
                  const SizedBox(height: 24),
                  const Text("SYSTEM STATUS",
                      style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 12),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 2.2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: [
                      _buildStatCard("Total Staff", "${staff.length}", Icons.people_outline, AppColors.supabaseGreen),
                      _buildStatCard("Pending Audit", "$unconfirmedCount", Icons.pending_outlined,
                          unconfirmedCount > 0 ? Colors.orangeAccent : AppColors.supabaseGreen),
                      _buildStatCard("Unverified", "$unverifiedStaff", Icons.how_to_reg_outlined, Colors.orangeAccent),
                      _buildStatCard("Network", _isOnline ? "STABLE" : "OFFLINE",
                          Icons.sensors, _isOnline ? AppColors.supabaseGreen : Colors.redAccent),
                    ],
                  ),

                  const SizedBox(height: 32),
                  const Text("QUICK ACCESS MODULES",
                      style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                  const SizedBox(height: 12),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    children: [
                      _buildModuleTile("Attendance", Icons.fact_check_outlined, "Daily Reports", () => _navTo(const DailyAttendanceReportScreen())),
                      _buildModuleTile("Scheduler", Icons.more_time_rounded, "Session Policy", () => _navTo(const SessionManagerScreen())),
                      _buildModuleTile("Performance", Icons.insights_rounded, "Appraisal KPI", () => _navTo(const AppraisalAnalyticsHub())),
                      _buildModuleTile("Staff Directory", Icons.badge_outlined, "Account Access", () => _navTo(const StaffManagementScreen())),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSyncingScreen() {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SpinKitPulse(color: AppColors.supabaseGreen, size: 80.0),
            const SizedBox(height: 30),
            Text("SYNCING CONTROL CENTER...",
                style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2)),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(int totalStaff, int unconfirmed) {
    return Drawer(
      backgroundColor: AppColors.supabaseDark,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppColors.supabaseBlack),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.supabaseGreen,
                      child: Icon(Icons.admin_panel_settings, color: Colors.black, size: 30)),
                  const SizedBox(height: 12),
                  const Text("SMS ADMIN",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1.2)),
                  Text(_supabase.auth.currentUser?.email ?? "admin@portal.edu",
                      style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // --- ANALYTICS GROUP ---
                _buildCollapsibleSection(
                  icon: Icons.analytics_outlined,
                  title: "ANALYTICS & REPORTS",
                  children: [
                    _drawerItem(Icons.insights_rounded, "Performance Hub", () => _navTo(const AppraisalAnalyticsHub())),
                    _drawerItem(
                        Icons.history_edu_outlined,
                        "Appraisal Audit",
                            () => _navTo(const AdminAppraisalView()),
                        trailing: unconfirmed > 0 ? _countBadge(unconfirmed) : null),
                  ],
                ),

                // --- NEW: OPERATIONAL LOGISTICS ---
                _buildCollapsibleSection(
                  icon: Icons.fact_check_outlined,
                  title: "OPERATIONAL LOGISTICS",
                  children: [
                    _drawerItem(Icons.today_outlined, "Daily Attendance Monitor", () => _navTo(const DailyAttendanceReportScreen())),
                    _drawerItem(Icons.more_time_rounded, "Session & Policy Scheduler", () => _navTo(const SessionManagerScreen())),
                  ],
                ),

                // --- ACADEMIC GROUP ---
                _buildCollapsibleSection(
                  icon: Icons.school_outlined,
                  title: "ACADEMIC MANAGEMENT",
                  children: [
                    _drawerItem(Icons.domain_add_outlined, "Classes & Subjects", () => _navTo(const AcademicSetupScreen())),
                    _drawerItem(Icons.connect_without_contact_outlined, "Subject Assignments", () => _navTo(const SubjectAssignmentScreen())),
                    _drawerItem(Icons.event_note_outlined, "Session Settings", () => _navTo(const AcademicSessionScreen())),
                  ],
                ),

                // --- STAFF CONTROL ---
                _buildCollapsibleSection(
                  icon: Icons.admin_panel_settings_outlined,
                  title: "STAFF CONTROL",
                  children: [
                    _drawerItem(
                        Icons.people_alt_outlined,
                        "Staff Directory",
                            () => _navTo(const StaffManagementScreen()),
                        trailing: Text("$totalStaff", style: const TextStyle(color: Colors.white24, fontSize: 13))),
                    _drawerItem(Icons.verified_user_outlined, "Verification Queue", () => _navTo(const StaffVerificationScreen())),
                  ],
                ),

                // --- LOCATION & SECURITY ---
                _buildCollapsibleSection(
                  icon: Icons.security_outlined,
                  title: "LOCATION & SECURITY",
                  children: [
                    _drawerItem(
                        Icons.fmd_good_outlined,
                        "Geofence Registry",
                            () => _navTo(const AttendanceZoneManagementScreen()),
                        color: AppColors.supabaseGreen.withOpacity(0.9)
                    ),
                    _drawerItem(
                      Icons.map_outlined,
                      "Zone Overview",
                          () => _navTo(const ZoneOverviewScreen()),
                    ),
                  ],
                ),

                const Divider(color: Colors.white10, height: 40),
                _drawerItem(Icons.terminal_rounded, "DEVELOPER", () => _navTo(const DeveloperScreen()), color: AppColors.supabaseGreen.withOpacity(0.7)),
              ],
            ),
          ),
          _drawerItem(Icons.logout, "GO REST", _confirmSignOut, isDestructive: true),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap, {bool isDestructive = false, Color color = Colors.white70, Widget? trailing}) {
    return ListTile(
      visualDensity: VisualDensity.compact,
      onTap: onTap,
      leading: Icon(icon, color: isDestructive ? Colors.redAccent : color, size: 22),
      title: Text(label,
          style: TextStyle(
              color: isDestructive ? Colors.redAccent : color,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1
          )
      ),
      trailing: trailing,
    );
  }

  Widget _buildCollapsibleSection({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Theme(
      data: ThemeData.dark().copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColors.supabaseGreen, size: 18),
        title: Text(
          title,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2
          ),
        ),
        iconColor: AppColors.supabaseGreen,
        collapsedIconColor: Colors.white24,
        childrenPadding: const EdgeInsets.only(left: 16),
        children: children,
      ),
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10)),
      child: Text("$count", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildActiveSessionBanner() {
    return StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('academic_sessions').stream(primaryKey: ['id']).eq('is_active', true),
        builder: (context, snapshot) {
          final session = snapshot.data?.isEmpty ?? true ? null : snapshot.data!.first;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
                color: AppColors.supabaseDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.05))
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_done_outlined, color: AppColors.supabaseGreen, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("CURRENT BROADCAST ENVIRONMENT", style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
                      Text(session != null ? "${session['academic_year']} — ${session['term']}" : "NOT CONFIGURED",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.supabaseDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            label.toUpperCase(),
            style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildModuleTile(String title, IconData icon, String subtitle, VoidCallback onTap) {
    return Material(
      color: AppColors.supabaseDark,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.supabaseGreen, size: 22),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.supabaseDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.2), width: 1),
        ),
        title: const Text(
            "TERMINATE SESSION?",
            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)
        ),
        content: const Text(
            "You are about to disconnect from the secure school node. Do you wish to proceed?",
            style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.5)
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ABORT", style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withOpacity(0.1),
              elevation: 0,
              side: BorderSide(color: Colors.redAccent.withOpacity(0.3), width: 0.5),
            ),
            onPressed: () {
              Navigator.pop(context);
              AuthService().signOut();
            },
            child: const Text("CONFIRM", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}