import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart' show Position;
import '../services/location_service.dart';

/// Location access and the member's approximate position, shared by Discover, Settings
/// and the permission screen.
class LocationStore extends ChangeNotifier {
  /// Null until first checked.
  LocationAccess? access;
  Position? position;
  /// The permission screen has been shown automatically this session.
  bool prompted = false;

  bool get granted => access == LocationAccess.granted;
  bool get needsAttention => access != null && !granted;

  Future<LocationAccess> refresh() => _apply(LocationService.status());
  Future<LocationAccess> request() => _apply(LocationService.request());

  Future<LocationAccess> _apply(Future<LocationAccess> read) async {
    final a = await read;
    if (a != access) {
      access = a;
      notifyListeners();
    }
    if (granted && position == null) _locate();
    return a;
  }

  Future<void> _locate() async {
    final p = await LocationService.current();
    if (p == null) return;
    position = p; // BACKEND: POST /location {lat, lng} so distances are real.
    notifyListeners();
  }
}

final locationStore = LocationStore();
