import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../app_status_service.dart';
import '../connection_monitor.dart';
import 'api_exception.dart';
import 'session_transport.dart';

typedef Json = Map<String, dynamic>;

/// JSON client for the PHP backend. Handles the session cookie, the CSRF header,
/// timeouts and turning error replies into [ApiException].
class ApiClient {
  ApiClient({SessionTransport? transport}) : _t = transport ?? SessionTransport();

  static final instance = ApiClient();

  final SessionTransport _t;

  Future<Json> get(String path) => _send('GET', path);
  Future<Json> post(String path, [Json? body]) => _send('POST', path, body: body);
  Future<Json> put(String path, [Json? body]) => _send('PUT', path, body: body);
  Future<Json> delete(String path, [Json? body]) => _send('DELETE', path, body: body);

  /// Forgets the local session (the server side is ended by `POST /auth/logout`).
  void clearSession() => _t.clear();

  Future<Json> _send(String method, String path, {Json? body, bool retried = false}) async {
    final mutating = method != 'GET';
    // Every write needs a CSRF token; the first GET starts a session and hands one out.
    if (mutating && _t.xsrfToken == null) await get('/auth/me');

    final req = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'))
      ..headers.addAll({'Accept': 'application/json', ..._t.sessionHeaders()});
    if (mutating) {
      final token = _t.xsrfToken;
      if (token != null) req.headers['X-XSRF-TOKEN'] = token;
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body ?? const {});
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _t.client.send(req).timeout(ApiConfig.timeout))
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      connectionMonitor.reportServerDown();
      throw const ApiException.network();
    } on http.ClientException {
      // Device online but no answer → the server is down (the monitor ignores this while offline).
      connectionMonitor.reportServerDown();
      throw const ApiException.network();
    }
    _t.absorb(res);

    final data = _decode(res.body);
    // 502/503/504: the server (or its database) is down — show the server error screen.
    if (res.statusCode == 503 && data?['maintenance'] == true) {
      appStatus.enterMaintenance(data?['error'] is String ? data!['error'] as String : null);
    } else if (const {502, 503, 504}.contains(res.statusCode)) {
      connectionMonitor.reportServerDown(data?['error'] is String ? data!['error'] as String : null);
    } else {
      connectionMonitor.reportServerOk();
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data ?? const {};

    final message = data?['error'] is String ? data!['error'] as String : null;
    // Session expired on the server -> its CSRF token no longer matches. Refresh once and retry.
    if (res.statusCode == 403 && !retried && (message?.contains('CSRF') ?? false)) {
      _t.clear();
      await get('/auth/me');
      return _send(method, path, body: body, retried: true);
    }
    final rawFields = data?['fields'];
    throw ApiException(
      statusCode: res.statusCode,
      message: message,
      fields: rawFields is Map
          ? {for (final e in rawFields.entries) if (e.value != null) '${e.key}': '${e.value}'}
          : const {},
    );
  }

  static Json? _decode(String body) {
    if (body.isEmpty) return null;
    try {
      final v = jsonDecode(body);
      return v is Json ? v : null;
    } on FormatException {
      return null;
    }
  }
}
