import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../services/auth_service.dart';
import '../../models/profile_model.dart';
import 'appraisal_list_screen.dart';

class DeptHeadDashboard extends StatefulWidget {
  const DeptHeadDashboard({super.key});

  @override
  State<DeptHeadDashboard> createState() => _DeptHeadDashboardState();
}

class _DeptHeadDashboardState extends State<DeptHeadDashboard> {
  final _supabase = Supabase.instance.client;
  bool _isInitialLoading = true;
  ProfileModel? _currentProfile;

  @override
  void initState() {
    super.initState();
    _handleInitialSync();
  }

  Future<void> _handleInitialSync() async {
    // 1. Load Profile
    _currentProfile = await AuthService().getCurrentProfile();
    // 2. Professional 5-second pulse delay
    await Future.delayed(const Duration(seconds: 5));
    if (mounted) setState(() => _isInitialLoading = false);
  }

  void _navTo(Widget screen) {
    Navigator.pop(context); // Close drawer
    Navigator.push(context, MaterialPageRoute(builder: (c) => screen));
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) return _buildSyncingScreen();

    final String dept = _currentProfile?.department ?? "Unassigned";

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _supabase.from('profiles').stream(primaryKey: ['id']).eq('department', dept),
      builder: (context, snapshot) {
        final staff = snapshot.data ?? [];
        final activeTeachers = staff.where((u) => u['is_active'] == true && u['is_dept_head'] == false).toList();

        return Scaffold(
          backgroundColor: AppColors.supabaseBlack,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: const Text("UNIT COMMAND",
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2, color: Colors.white38)),
          ),
          drawer: _buildModernDeptDrawer(dept, activeTeachers.length),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              const SizedBox(height: 10),
              _buildHeader(dept),
              const SizedBox(height: 40),

              _sectionLabel("DEPARTMENT STATUS"),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildStatCard("STAFF COUNT", "${activeTeachers.length}"),
                  const SizedBox(width: 12),
                  _buildStatCard("UNIT STATUS", "STABLE"),
                ],
              ),

              const SizedBox(height: 40),
              _sectionLabel("MANAGEMENT TOOLS"),
              const SizedBox(height: 16),

              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildActionTile("Score Staff", Icons.rate_review_outlined,
                          () => _navTo(AppraisalListScreen(department: dept))),
                  _buildActionTile("Logbook", Icons.auto_stories_outlined, () {}),
                  _buildActionTile("Staff List", Icons.diversity_3_outlined, () {}),
                  _buildActionTile("Unit Reports", Icons.analytics_outlined, () {}),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // --- UI PILLARS ---

  Widget _buildSyncingScreen() {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SpinKitPulse(color: AppColors.supabaseGreen, size: 80.0),
            const SizedBox(height: 30),
            Text("INITIALIZING DEPT TERMINAL",
                style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String dept) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_currentProfile?.fullName.toUpperCase() ?? "HEAD OF DEPT",
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.account_tree_outlined, color: AppColors.supabaseGreen, size: 14),
            const SizedBox(width: 8),
            Text("$dept Department", style: const TextStyle(color: Colors.white30, fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.supabaseDark.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          // Subtle highlight instead of thick border
          border: Border.all(color: Colors.white.withOpacity(0.03), width: 0.5),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(String title, IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.supabaseDark.withOpacity(0.4),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.02), width: 0.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.supabaseGreen, size: 28),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernDeptDrawer(String dept, int staffCount) {
    return Drawer(
      backgroundColor: AppColors.supabaseDark,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.black),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(radius: 24, backgroundColor: AppColors.supabaseGreen, child: Icon(Icons.folder_shared_outlined, color: Colors.black)),
                  const SizedBox(height: 12),
                  Text(dept.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  const Text("DEPARTMENTAL ROOT", style: TextStyle(color: Colors.white24, fontSize: 9)),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _drawerItem(Icons.dashboard_outlined, "Overview", () => Navigator.pop(context)),
                _drawerItem(Icons.checklist_rtl_outlined, "Appraisal Entry",
                        () => _navTo(AppraisalListScreen(department: dept))),
                _drawerItem(Icons.group_outlined, "My Staff", () {},
                    trailing: Text("$staffCount", style: const TextStyle(color: Colors.white24, fontSize: 12))),
                const Divider(color: Colors.white10, height: 40),
                _drawerItem(Icons.logout, "Exit Dashboard", () => AuthService().signOut(), color: Colors.redAccent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(text,
      style: TextStyle(color: AppColors.supabaseGreen.withOpacity(0.4), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5));

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white70, Widget? trailing}) {
    return ListTile(
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w500)),
      trailing: trailing,
      onTap: onTap,
    );
  }
}