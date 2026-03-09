import 'dart:math';
import 'package:geolocator/geolocator.dart';

class GeofenceService {
  /// Returns the distance in meters between two points
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // Math.PI / 180
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)) * 1000; // 2 * R * asin...
  }

  /// Checks if the current location is inside any active zone
  static Map<String, dynamic>? findActiveZone(Position current, List<Map<String, dynamic>> zones) {
    for (var zone in zones) {
      final double zoneLat = zone['latitude'];
      final double zoneLng = zone['longitude'];
      final double radius = (zone['radius_meters'] as int).toDouble();

      final distance = calculateDistance(current.latitude, current.longitude, zoneLat, zoneLng);

      if (distance <= radius) {
        return zone; // Found the active zone!
      }
    }
    return null; // Outside all zones
  }
}