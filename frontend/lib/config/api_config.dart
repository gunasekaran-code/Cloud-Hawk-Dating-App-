import 'package:flutter/foundation.dart';

/// Where the PHP backend (`backend/api`) is served.
///
/// Defaults suit `php -S localhost:8000 api/index.php` on this computer.
/// Override per run, e.g. for a real phone on the same Wi-Fi:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
abstract final class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api';
    return 'http://localhost:8000/api';
  }

  static const timeout = Duration(seconds: 15);

  /// Sign in / sign up without the backend: any valid email + 8-character password gets in.
  /// Turn off once the API is running: flutter run --dart-define=MOCK_AUTH=false
  static const mockAuth = bool.fromEnvironment('MOCK_AUTH', defaultValue: true);
}
