import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

/// Where location access stands. [serviceOff]: the device's location services are off.
enum LocationAccess { granted, denied, blocked, serviceOff }

/// Location permission + an approximate position, normalised across platforms.
/// Platforms without the plugin report [LocationAccess.granted] (as camera access does).
class LocationService {
  static Future<LocationAccess> status() => _guard(() async {
        if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
        return _map(await Geolocator.checkPermission());
      });

  /// Shows the system prompt if it hasn't been answered yet.
  static Future<LocationAccess> request() => _guard(() async {
        if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
        var p = await Geolocator.checkPermission();
        if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
        return _map(p);
      });

  /// App settings when access is blocked; the device's location settings when they're off.
  static Future<bool> openSettings(LocationAccess access) async {
    try {
      return access == LocationAccess.serviceOff
          ? await Geolocator.openLocationSettings()
          : await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Approximate position (city-block accuracy is plenty for "3 km away").
  static Future<Position?> current() async {
    try {
      return await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)));
    } catch (_) {
      return null;
    }
  }

  static LocationAccess _map(LocationPermission p) => switch (p) {
        LocationPermission.whileInUse || LocationPermission.always => LocationAccess.granted,
        LocationPermission.deniedForever => LocationAccess.blocked,
        LocationPermission.denied || LocationPermission.unableToDetermine => LocationAccess.denied,
      };

  static Future<LocationAccess> _guard(Future<LocationAccess> Function() read) async {
    try {
      return await read();
    } on MissingPluginException {
      return LocationAccess.granted;
    } on UnimplementedError {
      return LocationAccess.granted;
    } on PlatformException {
      return LocationAccess.granted;
    }
  }
}
