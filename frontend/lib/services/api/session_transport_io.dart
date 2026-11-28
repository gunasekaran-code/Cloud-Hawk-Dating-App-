import 'package:http/http.dart' as http;
import 'session_transport.dart';

SessionTransport createTransport() => _IoTransport();

/// Android, iOS and desktop: a small in-memory cookie jar.
class _IoTransport implements SessionTransport {
  @override
  final http.Client client = http.Client();

  final _cookies = <String, String>{};

  @override
  String? get xsrfToken => _cookies['XSRF-TOKEN'];

  @override
  Map<String, String> sessionHeaders() => {
        if (_cookies.isNotEmpty) 'Cookie': _cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
      };

  @override
  void absorb(http.BaseResponse response) {
    final raw = response.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    // package:http joins repeated Set-Cookie headers with ",". Split only where a new
    // "name=" starts, so commas inside "expires=Thu, 13 Nov 2026 …" are kept.
    for (final cookie in raw.split(RegExp(r',(?=\s*[^;,\s]+=)'))) {
      final parts = cookie.split(';');
      final pair = parts.first.trim();
      final eq = pair.indexOf('=');
      if (eq <= 0) continue;
      final name = pair.substring(0, eq), value = pair.substring(eq + 1);
      final removed = value.isEmpty || value == 'deleted' ||
          parts.skip(1).any((a) => a.trim().toLowerCase() == 'max-age=0');
      if (removed) {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
  }

  @override
  void clear() => _cookies.clear();
}
