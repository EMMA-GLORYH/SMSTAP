import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class AttendanceZoneSetupScreen extends StatefulWidget {
  final Map<String, dynamic>? zone; // Null means "Create", non-null means "Edit"
  const AttendanceZoneSetupScreen({super.key, this.zone});

  @override
  State<AttendanceZoneSetupScreen> createState() => _AttendanceZoneSetupScreenState();
}

class _AttendanceZoneSetupScreenState extends State<AttendanceZoneSetupScreen> {
  final _supabase = Supabase.instance.client;
  final _nameController = TextEditingController();

  Position? _currentPosition;
  double _radius = 50.0;
  bool _isClassroom = false;
  bool _isActive = true;
  bool _isLoadingGps = false;
  bool _isSaving = false;

  bool get _isEditMode => widget.zone != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      _nameController.text = widget.zone!['name'] ?? "";
      _radius = (widget.zone!['radius_meters'] as int).toDouble();
      _isClassroom = widget.zone!['is_classroom_zone'] ?? false;
      _isActive = widget.zone!['is_active'] ?? true;

      // If we have existing coordinates, simulate a Position object
      if (widget.zone!['latitude'] != null) {
        _currentPosition = Position(
          latitude: widget.zone!['latitude'],
          longitude: widget.zone!['longitude'],
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingGps = true;
      _currentPosition = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Location services are disabled.';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Location permissions denied.';
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentPosition = position;
        _isLoadingGps = false;
      });
    } catch (e) {
      setState(() => _isLoadingGps = false);
      _showFloatingError(e.toString());
    }
  }

  void _showFloatingError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveZone() async {
    if (_nameController.text.isEmpty || (_currentPosition == null && !_isEditMode)) {
      _showFloatingError("Required: Zone Name and GPS Anchor.");
      return;
    }

    setState(() => _isSaving = true);
    try {
      final zoneData = {
        'name': _nameController.text.trim(),
        'radius_meters': _radius.toInt(),
        'is_classroom_zone': _isClassroom,
        'is_active': _isActive,
      };

      // Only update location columns if a new scan was performed
      if (_currentPosition != null) {
        zoneData['latitude'] = _currentPosition!.latitude;
        zoneData['longitude'] = _currentPosition!.longitude;
        zoneData['center_point'] = 'POINT(${_currentPosition!.longitude} ${_currentPosition!.latitude})';
      }

      if (_isEditMode) {
        await _supabase.from('attendance_zones').update(zoneData).eq('id', widget.zone!['id']);
      } else {
        await _supabase.from('attendance_zones').insert(zoneData);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showFloatingError("Save Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: Text(_isEditMode ? "EDIT REGISTRY" : "GEOFENCE REGISTRY",
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader("ZONE IDENTITY"),
            _buildTextField("Assign Zone Name (e.g. Science Lab)", _nameController),
            const SizedBox(height: 30),
            _sectionHeader("GEOSPATIAL ANCHOR"),
            _buildGpsCard(),
            const SizedBox(height: 30),
            _sectionHeader("CONFIGURATION"),
            _buildRadiusSlider(),
            _buildClassroomToggle(),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("ZONE STATUS (ACTIVE)", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              subtitle: const Text("Disable to bypass tracking for this zone", style: TextStyle(color: Colors.white38, fontSize: 10)),
              value: _isActive,
              activeColor: AppColors.supabaseGreen,
              onChanged: (v) => setState(() => _isActive = v),
            ),

            const SizedBox(height: 40),
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.supabaseDark, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: Column(
        children: [
          if (_currentPosition == null)
            const Text("NO COORDINATES CAPTURED", style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold))
          else
            Column(
              children: [
                Text("LAT: ${_currentPosition!.latitude}", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                Text("LNG: ${_currentPosition!.longitude}", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
              ],
            ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: _currentPosition == null ? AppColors.supabaseGreen : Colors.white10, minimumSize: const Size(double.infinity, 50)),
            onPressed: _isLoadingGps ? null : _getCurrentLocation,
            icon: _isLoadingGps ? const SpinKitDoubleBounce(color: Colors.black, size: 20) : Icon(Icons.location_searching, color: _currentPosition == null ? Colors.black : Colors.white),
            label: Text(_currentPosition == null ? "CAPTURE GPS" : "RE-SCAN LOCATION", style: TextStyle(color: _currentPosition == null ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildRadiusSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("GEOFENCE RADIUS", style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold)),
            Text("${_radius.toInt()} Meters", style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 12, fontWeight: FontWeight.w900)),
          ],
        ),
        Slider(value: _radius, min: 10, max: 200, activeColor: AppColors.supabaseGreen, onChanged: (v) => setState(() => _radius = v)),
      ],
    );
  }

  Widget _buildClassroomToggle() {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text("CLASSROOM MODE", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      value: _isClassroom,
      activeColor: AppColors.supabaseGreen,
      onChanged: (v) => setState(() => _isClassroom = v),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.supabaseGreen),
        onPressed: _isSaving ? null : _saveZone,
        child: _isSaving ? const SpinKitThreeBounce(color: Colors.black, size: 20) : Text(_isEditMode ? "UPDATE REGISTRY" : "INITIALIZE ZONE", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(title, style: const TextStyle(color: AppColors.supabaseGreen, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)));

  Widget _buildTextField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(hintText: label, hintStyle: const TextStyle(color: Colors.white12, fontSize: 12), enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)), focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.supabaseGreen))),
    );
  }
}