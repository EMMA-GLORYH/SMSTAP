import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';
import 'attendance_zone_setup_screen.dart';

class AttendanceZoneManagementScreen extends StatefulWidget {
  const AttendanceZoneManagementScreen({super.key});

  @override
  State<AttendanceZoneManagementScreen> createState() => _AttendanceZoneManagementScreenState();
}

class _AttendanceZoneManagementScreenState extends State<AttendanceZoneManagementScreen> {
  final _supabase = Supabase.instance.client;

  Future<void> _deleteZone(String id) async {
    try {
      await _supabase.from('attendance_zones').delete().eq('id', id);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("ZONE MANAGEMENT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_outlined, color: AppColors.supabaseGreen),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AttendanceZoneSetupScreen())),
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('attendance_zones').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: SpinKitPulse(color: AppColors.supabaseGreen));
          final zones = snapshot.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: zones.length,
            separatorBuilder: (c, i) => const SizedBox(height: 12),
            itemBuilder: (c, i) => _buildZoneCard(zones[i]),
          );
        },
      ),
    );
  }

  Widget _buildZoneCard(Map<String, dynamic> zone) {
    final bool isClassroom = zone['is_classroom_zone'] ?? false;
    final bool isActive = zone['is_active'] ?? true;

    return Opacity(
      opacity: isActive ? 1.0 : 0.5,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.supabaseDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? Colors.white10 : Colors.redAccent.withOpacity(0.3)),
        ),
        child: ListTile(
          onTap: () => _showManagementOptions(zone),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          leading: CircleAvatar(
            backgroundColor: isClassroom ? Colors.blueAccent.withOpacity(0.1) : AppColors.supabaseGreen.withOpacity(0.1),
            child: Icon(isClassroom ? Icons.meeting_room_outlined : Icons.school_outlined,
                color: isClassroom ? Colors.blueAccent : AppColors.supabaseGreen, size: 20),
          ),
          title: Text(zone['name'].toString().toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: Text(isActive ? "STATUS: OPERATIONAL" : "STATUS: OFFLINE",
              style: TextStyle(color: isActive ? AppColors.supabaseGreen : Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
          trailing: const Icon(Icons.more_horiz, color: Colors.white24),
        ),
      ),
    );
  }

  void _showManagementOptions(Map<String, dynamic> zone) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.supabaseDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(zone['name'].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(height: 20),
            _actionTile(Icons.edit_outlined, "EDIT REGISTRY", Colors.white, () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (c) => AttendanceZoneSetupScreen(zone: zone)));
            }),
            _actionTile(
                zone['is_active'] ? Icons.power_settings_new : Icons.play_arrow,
                zone['is_active'] ? "DEACTIVATE ZONE" : "ACTIVATE ZONE",
                zone['is_active'] ? Colors.orangeAccent : AppColors.supabaseGreen,
                    () async {
                  Navigator.pop(context);
                  await _supabase.from('attendance_zones').update({'is_active': !zone['is_active']}).eq('id', zone['id']);
                }
            ),
            _actionTile(Icons.delete_forever_outlined, "REMOVE PERMANENTLY", Colors.redAccent, () {
              Navigator.pop(context);
              _showDeleteDialog(zone['id'], zone['name']);
            }),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
      onTap: onTap,
    );
  }

  void _showDeleteDialog(String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.supabaseDark,
        title: Text("DELETE $name?", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          TextButton(onPressed: () { _deleteZone(id); Navigator.pop(context); }, child: const Text("DELETE", style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
  }
}