import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Detects the user's current ISO country code using GPS + reverse geocoding.
class LocationService {
  Future<String?> detectCurrentCountryIso() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 10),
      ),
    );

    final placemarks = await Geocoding().placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isEmpty) return null;
    final iso = placemarks.first.isoCountryCode;
    if (iso == null || iso.trim().isEmpty) return null;
    return iso.trim().toUpperCase();
  }
}
