import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../services/geofence_service.dart';

class StaffAttendanceScreen extends StatefulWidget {
  const StaffAttendanceScreen({super.key});

  @override
  State<StaffAttendanceScreen> createState() => _StaffAttendanceScreenState();
}

class _StaffAttendanceScreenState extends State<StaffAttendanceScreen> {
  final _supabase = Supabase.instance.client;
  final _reasonController = TextEditingController();

  Position? _currentPosition;
  Map<String, dynamic>? _detectedZone;
  Map<String, dynamic>? _currentSession;

  bool _isLocating = false;
  bool _isSubmitting = false;
  bool _isInside = false;

  @override
  void initState() {
    super.initState();
    _fetchSessionInfo();
  }

  Future<void> _fetchSessionInfo() async {
    try {
      final session = await _supabase
          .from('school_sessions')
          .select()
          .eq('session_date', DateFormat('yyyy-MM-dd').format(DateTime.now()))
          .maybeSingle();
      if (mounted) setState(() => _currentSession = session);
    } catch (e) {
      debugPrint("Session fetch error: $e");
    }
  }

  Future<void> _handleLocationPermission() async {
    setState(() { _isLocating = true; _currentPosition = null; });
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'GPS is OFF. Please enable Location Services.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Permission denied.';
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      );

      final List<dynamic> zonesData = await _supabase
          .from('attendance_zones')
          .select()
          .eq('is_active', true);

      final List<Map<String, dynamic>> zones = List<Map<String, dynamic>>.from(zonesData);
      final zone = GeofenceService.findActiveZone(position, zones);

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _detectedZone = zone;
          _isInside = zone != null;
          _isLocating = false;
        });
      }
    } on TimeoutException {
      if (mounted) { setState(() => _isLocating = false); _showError("GPS Timeout. Try moving outdoors."); }
    } catch (e) {
      if (mounted) { setState(() => _isLocating = false); _showError(e.toString()); }
    }
  }

  Future<void> _submitAttendance() async {
    final now = DateTime.now();

    // FIX: Check Cutoff Logic
    if (_isPastCutoff(now, _currentSession)) {
      _showError("SYSTEM LOCK: Portal closed at ${_currentSession?['cutoff_time']}");
      return;
    }

    if (!_isInside && _reasonController.text.isEmpty) {
      _showError("Reason required for off-site marking.");
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final userId = _supabase.auth.currentUser!.id;
      final status = _determineStatus(now, _currentSession);
      final String pointWkt = 'POINT(${_currentPosition!.longitude} ${_currentPosition!.latitude})';

      await _supabase.from('attendance_logs').insert({
        'user_id': userId,
        'zone_id': _detectedZone?['id'],
        'status': status,
        'actual_location': pointWkt,
        'is_outside_zone': !_isInside,
        'no_school_reason': !_isInside ? _reasonController.text.trim() : null,
        // topic_taught removed per request
      });

      if (mounted) {
        _showSuccess("Logged as ${status.toUpperCase()}");
        Navigator.pop(context);
      }
    } catch (e) {
      _showError("Submission failed: $e");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // FIX: Robust Parser for PostgreSQL Time format (HH:mm:ss)
  DateTime _parseTime(String timeStr, DateTime relativeDate) {
    final parts = timeStr.split(':');
    return DateTime(
      relativeDate.year, relativeDate.month, relativeDate.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  bool _isPastCutoff(DateTime now, Map<String, dynamic>? session) {
    if (session == null || session['cutoff_time'] == null) return false;
    final cutoff = _parseTime(session['cutoff_time'], now);
    return now.isAfter(cutoff);
  }

  String _determineStatus(DateTime markedTime, Map<String, dynamic>? session) {
    if (session == null) return 'present';

    final String startStr = session['start_time'] ?? "08:00:00";
    final int grace = session['late_threshold_minutes'] ?? 20;

    final DateTime startTime = _parseTime(startStr, markedTime);
    final DateTime lateLimit = startTime.add(Duration(minutes: grace));

    return (markedTime.isBefore(lateLimit) || markedTime.isAtSameMomentAs(lateLimit)) ? 'present' : 'late';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: Text(_currentSession?['title']?.toUpperCase() ?? "SECURE ATTENDANCE", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
      ),
      body: _currentPosition == null ? _buildPermissionGate() : _isLocating ? _buildLoadingState() : _buildAttendanceForm(),
    );
  }

  Widget _buildPermissionGate() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.location_on_outlined, color: AppColors.supabaseGreen, size: 60),
          const SizedBox(height: 20),
          const Text("GPS AUTHENTICATION REQUIRED", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 40),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen),
            onPressed: _handleLocationPermission,
            child: const Text("INITIALIZE SCAN", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceForm() {
    bool isLocked = _isPastCutoff(DateTime.now(), _currentSession);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _buildStatusCard(),
          const SizedBox(height: 30),
          _buildPolicyInfoTile(),
          const SizedBox(height: 30),
          if (isLocked)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.redAccent.withOpacity(0.1),
              child: const Text("PORTAL CLOSED: Cutoff time reached.", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          if (!_isInside && !isLocked) _buildTextField("Reason for off-site marking...", _reasonController, Icons.warning_amber_rounded, maxLines: 3),
          const SizedBox(height: 40),
          _buildSubmitButton(isLocked),
        ],
      ),
    );
  }

  Widget _buildPolicyInfoTile() {
    final startTime = _currentSession?['start_time'] ?? "08:00";
    final cutoffTime = _currentSession?['cutoff_time'] ?? "21:00";
    final grace = _currentSession?['late_threshold_minutes'] ?? 20;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, color: Colors.white24, size: 20),
              const SizedBox(width: 15),
              Text("Start: $startTime", style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text("Grace: ${grace}m", style: const TextStyle(color: Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(color: Colors.white10, height: 20),
          Row(
            children: [
              const Icon(Icons.lock_clock_outlined, color: Colors.redAccent, size: 16),
              const SizedBox(width: 15),
              Text("Cutoff (Lock): $cutoffTime", style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(_isInside ? Icons.verified_user_rounded : Icons.location_off_rounded, size: 48, color: _isInside ? AppColors.supabaseGreen : Colors.redAccent),
          const SizedBox(height: 16),
          Text(_isInside ? "LOCATION VERIFIED" : "OUTSIDE SCHOOL ZONE", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
          Text(_isInside ? "Zone: ${_detectedZone!['name']}" : "GPS mismatch", style: const TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(bool isLocked) {
    return SizedBox(
      width: double.infinity, height: 60,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isLocked ? Colors.white10 : (_isInside ? AppColors.supabaseGreen : Colors.orangeAccent),
        ),
        onPressed: (_isSubmitting || isLocked) ? null : _submitAttendance,
        child: _isSubmitting
            ? const SpinKitThreeBounce(color: Colors.black, size: 20)
            : Text(isLocked ? "PORTAL LOCKED" : "MARK ATTENDANCE",
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
      ),
    );
  }

  Widget _buildLoadingState() => const Center(child: SpinKitRipple(color: AppColors.supabaseGreen, size: 100));
  Widget _buildTextField(String hint, TextEditingController controller, IconData icon, {int maxLines = 1}) {
    return TextField(controller: controller, maxLines: maxLines, style: const TextStyle(color: Colors.white), decoration: InputDecoration(prefixIcon: Icon(icon, color: Colors.white24), hintText: hint, hintStyle: const TextStyle(color: Colors.white12), filled: true, fillColor: Colors.white.withOpacity(0.03), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)));
  }
  void _showError(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: Colors.redAccent));
  void _showSuccess(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), backgroundColor: AppColors.supabaseGreen));
}