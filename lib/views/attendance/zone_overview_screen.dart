import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../core/constants.dart';

class ZoneOverviewScreen extends StatefulWidget {
  const ZoneOverviewScreen({super.key});

  @override
  State<ZoneOverviewScreen> createState() => _ZoneOverviewScreenState();
}

class _ZoneOverviewScreenState extends State<ZoneOverviewScreen> {
  final _supabase = Supabase.instance.client;
  final Completer<GoogleMapController> _controller = Completer();

  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  bool _isLoading = true;

  // Default camera position (centered on Ghana/your region)
  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(5.8143, -0.9892), // Default to Akim Oda area
    zoom: 15,
  );

  @override
  void initState() {
    super.initState();
    _fetchAndPlotZones();
  }

  Future<void> _fetchAndPlotZones() async {
    try {
      final data = await _supabase.from('attendance_zones').select();

      final Set<Marker> newMarkers = {};
      final Set<Circle> newCircles = {};

      for (var zone in data) {
        // FIX: Use the new direct double columns
        final double? lat = zone['latitude']?.toDouble();
        final double? lng = zone['longitude']?.toDouble();

        // Skip if data is missing for old rows
        if (lat == null || lng == null) continue;

        final double radius = (zone['radius_meters'] as int).toDouble();
        final bool isClassroom = zone['is_classroom_zone'] ?? false;
        final LatLng position = LatLng(lat, lng);

        // Add Marker
        newMarkers.add(
          Marker(
            markerId: MarkerId(zone['id'].toString()),
            position: position,
            infoWindow: InfoWindow(
              title: zone['name'],
              snippet: isClassroom ? "Classroom Mode Active" : "General Zone",
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                isClassroom ? BitmapDescriptor.hueBlue : BitmapDescriptor.hueGreen
            ),
          ),
        );

        // Add Radius Circle
        newCircles.add(
          Circle(
            circleId: CircleId("circle_${zone['id']}"),
            center: position,
            radius: radius,
            fillColor: isClassroom
                ? Colors.blueAccent.withOpacity(0.2)
                : AppColors.supabaseGreen.withOpacity(0.2),
            strokeColor: isClassroom ? Colors.blueAccent : AppColors.supabaseGreen,
            strokeWidth: 2,
          ),
        );
      }

      setState(() {
        _markers = newMarkers;
        _circles = newCircles;
        _isLoading = false;
      });

      if (newMarkers.isNotEmpty) {
        final GoogleMapController controller = await _controller.future;
        controller.animateCamera(CameraUpdate.newLatLngZoom(newMarkers.first.position, 16));
      }

    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Full Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Map Load Error: $e"), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.supabaseBlack,
      appBar: AppBar(
        title: const Text("GEOSPATIAL OVERVIEW",
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
        backgroundColor: AppColors.supabaseDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.supabaseGreen),
            onPressed: _fetchAndPlotZones,
          )
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialPosition,
            markers: _markers,
            circles: _circles,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            mapType: MapType.hybrid, // Hybrid shows buildings and trees for better geofencing context
            onMapCreated: (GoogleMapController controller) {
              _controller.complete(controller);
            },
          ),
          if (_isLoading)
            Container(
              color: AppColors.supabaseBlack.withOpacity(0.8),
              child: const Center(child: SpinKitFoldingCube(color: AppColors.supabaseGreen, size: 40)),
            ),
          // Legend Overlay
          PositionErrorOverlay(),
        ],
      ),
    );
  }
}

class PositionErrorOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 100,
      left: 10,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.supabaseDark.withOpacity(0.9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _legendRow(Colors.green, "School Perimeter"),
            const SizedBox(height: 6),
            _legendRow(Colors.blue, "Classroom Zone"),
          ],
        ),
      ),
    );
  }

  Widget _legendRow(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      ],
    );
  }
}