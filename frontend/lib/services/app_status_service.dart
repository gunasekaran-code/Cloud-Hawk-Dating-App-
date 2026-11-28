import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import '../config/api_config.dart';

/// What the app should do right now, from `GET /app/status`.
///
/// BACKEND: add this route. Expected JSON (every field optional):
/// ```json
/// { "maintenance": false, "maintenance_message": "…", "maintenance_until": "2026-11-20T18:30:00Z",
///   "min_version": "1.0.0", "latest_version": "1.2.0",
///   "android_url": "https://play.google.com/…", "ios_url": "https://apps.apple.com/…" }
/// ```
/// The backend can also answer any request with `503 {"maintenance": true, "error": "…"}`.
@immutable
class AppStatus {
  final bool maintenance;
  final String? maintenanceMessage;
  final DateTime? maintenanceUntil;
  final String? minVersion, latestVersion, androidUrl, iosUrl;

  const AppStatus({this.maintenance = false, this.maintenanceMessage, this.maintenanceUntil,
      this.minVersion, this.latestVersion, this.androidUrl, this.iosUrl});

  static const ok = AppStatus();

  factory AppStatus.fromJson(Map<String, dynamic> j) => AppStatus(
        maintenance: j['maintenance'] == true,
        maintenanceMessage: j['maintenance_message'] as String?,
        maintenanceUntil: DateTime.tryParse(j['maintenance_until'] as String? ?? '')?.toLocal(),
        minVersion: j['min_version'] as String?,
        latestVersion: j['latest_version'] as String?,
        androidUrl: j['android_url'] as String?,
        iosUrl: j['ios_url'] as String?,
      );
}

/// Store pages for "Update now" when the server doesn't send them.
abstract final class StoreLinks {
  static const android = 'https://play.google.com/store/apps/details?id=com.example.amour';
  /// TODO: replace with the real App Store link once the app is published.
  static const ios = 'https://apps.apple.com/app/id0000000000';
}

class AppStatusService {
  /// Preview a screen without a backend:
  ///   flutter run --dart-define=APP_STATUS=maintenance   (or update, soft_update)
  static const _preview = String.fromEnvironment('APP_STATUS');

  /// The installed version, e.g. "1.0.0".
  static Future<String> currentVersion() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      return '0.0.0';
    }
  }

  /// Never throws: if the status can't be read, the app carries on as normal.
  static Future<AppStatus> fetch() async {
    switch (_preview) {
      case 'maintenance':
        return AppStatus(maintenance: true, maintenanceUntil: DateTime.now().add(const Duration(minutes: 45)));
      case 'update':
        return const AppStatus(minVersion: '99.0.0', latestVersion: '99.0.0');
      case 'soft_update':
        return const AppStatus(latestVersion: '99.0.0');
    }
    try {
      // Plain request (not ApiClient): a missing route or a stopped server must not
      // trigger the server-error screen.
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/app/status'),
          headers: const {'Accept': 'application/json'}).timeout(const Duration(seconds: 6));
      if (res.statusCode == 503) {
        final data = _decode(res.body);
        if (data?['maintenance'] == true) return AppStatus.fromJson(data!);
      }
      if (res.statusCode != 200) return AppStatus.ok;
      final data = _decode(res.body);
      return data == null ? AppStatus.ok : AppStatus.fromJson(data);
    } catch (_) {
      return AppStatus.ok;
    }
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final v = jsonDecode(body);
      return v is Map<String, dynamic> ? v : null;
    } catch (_) {
      return null;
    }
  }

  /// Compares dotted versions: negative when [a] < [b]. "1.10.0" > "1.9.2"; build suffixes ignored.
  static int compareVersions(String a, String b) {
    List<int> parts(String v) =>
        v.split('+').first.split('.').map((p) => int.tryParse(p.replaceAll(RegExp(r'\D'), '')) ?? 0).toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }
}

/// What blocks the app: maintenance, or a version that's too old.
enum AppBlock { maintenance, update }

/// Holds the latest status and the installed version; drives the maintenance / update screens.
class AppStatusStore extends ChangeNotifier {
  AppStatus status = AppStatus.ok;
  String version = '0.0.0';
  /// The optional-update sheet was shown (or dismissed) this session.
  bool softUpdateHandled = false;
  Timer? _poll;

  AppBlock? get block {
    if (status.maintenance) return AppBlock.maintenance;
    final min = status.minVersion;
    if (min != null && AppStatusService.compareVersions(version, min) < 0) return AppBlock.update;
    return null;
  }

  /// A newer version exists but this one still works.
  bool get softUpdateAvailable {
    final latest = status.latestVersion;
    return block == null && latest != null && AppStatusService.compareVersions(version, latest) < 0;
  }

  Future<void> start() async {
    version = await AppStatusService.currentVersion();
    await refresh();
  }

  Future<void> refresh() async {
    _apply(await AppStatusService.fetch());
  }

  /// Any API reply of `503 {"maintenance": true}` switches maintenance on straight away.
  void enterMaintenance(String? message) =>
      _apply(AppStatus(maintenance: true, maintenanceMessage: message ?? status.maintenanceMessage,
          maintenanceUntil: status.maintenanceUntil, minVersion: status.minVersion,
          latestVersion: status.latestVersion, androidUrl: status.androidUrl, iosUrl: status.iosUrl));

  @visibleForTesting
  void debugSet(AppStatus s) => _apply(s);

  void _apply(AppStatus s) {
    status = s;
    // While in maintenance, look again every minute so the app reopens by itself.
    _poll?.cancel();
    if (s.maintenance) _poll = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    notifyListeners();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}

final appStatus = AppStatusStore();
