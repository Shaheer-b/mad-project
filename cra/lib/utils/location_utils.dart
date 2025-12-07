import 'package:latlong2/latlong.dart';

class LocationUtils {
  /// Parse coordinates from location string
  /// Location can be either:
  /// - "lat, lng" format (e.g., "40.7128, -74.0060")
  /// - Address string (returns null)
  static LatLng? parseCoordinates(String location) {
    if (location.isEmpty) return null;
    
    // Try to parse as "lat, lng"
    final parts = location.split(',');
    if (parts.length == 2) {
      final lat = double.tryParse(parts[0].trim());
      final lng = double.tryParse(parts[1].trim());
      if (lat != null && lng != null) {
        return LatLng(lat, lng);
      }
    }
    
    return null;
  }

  /// Check if location string contains coordinates
  static bool hasCoordinates(String location) {
    return parseCoordinates(location) != null;
  }
}

