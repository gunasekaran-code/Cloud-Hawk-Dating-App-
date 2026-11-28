import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'api/api_client.dart';

/// What's stopping the app from working: no network at all, or our server can't be reached.
enum ConnectionProblem { offline, server }

/// Watches the device's network and the API's health. [problem] drives the full-screen
/// connection error page shown over the app.
class ConnectionMonitor extends ChangeNotifier {
  bool _offline = false, _serverDown = false;
  /// The server's own message, shown in debug builds to help while developing.
  String? detail;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  ConnectionProblem? get problem =>
      _offline ? ConnectionProblem.offline : _serverDown ? ConnectionProblem.server : null;

  /// Starts listening for network changes. Safe to call more than once.
  Future<void> start() async {
    if (_sub != null) return;
    try {
      _sub = Connectivity().onConnectivityChanged.listen(_onNetwork);
      _onNetwork(await Connectivity().checkConnectivity());
    } catch (_) {
      // No plugin on this platform: assume online.
    }
  }

  void _onNetwork(List<ConnectivityResult> results) {
    final offline = results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (offline == _offline) return;
    _offline = offline;
    notifyListeners();
  }

  /// The API couldn't be reached although the device is online, or answered 502/503/504.
  void reportServerDown([String? message]) {
    detail = message;
    if (_serverDown) return;
    _serverDown = true;
    notifyListeners();
  }

  void reportServerOk() {
    if (!_serverDown) return;
    _serverDown = false;
    detail = null;
    notifyListeners();
  }

  /// "Try again": re-checks the network, then pings the API. True when everything works.
  Future<bool> retry() async {
    try {
      _onNetwork(await Connectivity().checkConnectivity());
    } catch (_) {}
    if (_offline) return false;
    if (_serverDown) {
      try {
        await ApiClient.instance.get('/auth/me'); // reports ok / down itself
      } catch (_) {}
    }
    return problem == null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final connectionMonitor = ConnectionMonitor();
