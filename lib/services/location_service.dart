import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Why obtaining the location failed, so the UI can show the right message.
enum LocationError { serviceDisabled, denied, deniedForever, unknown }

/// Typed result of a location request.
sealed class LocationResult {
  const LocationResult();
}

class LocationSuccess extends LocationResult {
  final Position position;
  const LocationSuccess(this.position);
}

class LocationFailure extends LocationResult {
  final LocationError error;
  const LocationFailure(this.error);
}

/// Wraps geolocator + geocoding so the UI never has to deal with raw
/// permission plumbing and never crashes on a failed geocode.
class LocationService {
  /// Resolves the device location, handling the service + permission states.
  Future<LocationResult> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationFailure(LocationError.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationFailure(LocationError.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationFailure(LocationError.deniedForever);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      return LocationSuccess(position);
    } catch (_) {
      return const LocationFailure(LocationError.unknown);
    }
  }

  /// Reverse-geocodes to a human-readable address ("street, subLocality,
  /// locality"). Falls back to "lat, lng" (4 decimals) when the geocoder
  /// returns nothing or there is no network — so the UI never breaks.
  Future<String> addressFromLatLng(double lat, double lng) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return _coords(lat, lng);
      final p = placemarks.first;
      final parts = <String?>[p.street, p.subLocality, p.locality]
          .where((s) => s != null && s.trim().isNotEmpty)
          .cast<String>()
          .toList();
      if (parts.isEmpty) return _coords(lat, lng);
      return parts.join(', ');
    } catch (_) {
      return _coords(lat, lng);
    }
  }

  String _coords(double lat, double lng) =>
      '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
}
