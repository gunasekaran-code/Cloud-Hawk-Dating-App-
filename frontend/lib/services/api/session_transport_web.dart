import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;
import 'session_transport.dart';

SessionTransport createTransport() => _WebTransport();

/// Web: the browser keeps the cookies; `withCredentials` makes it send them cross-origin.
class _WebTransport implements SessionTransport {
  @override
  final http.Client client = BrowserClient()..withCredentials = true;

  @override
  String? get xsrfToken {
    for (final c in web.document.cookie.split(';')) {
      final pair = c.trim();
      if (pair.startsWith('XSRF-TOKEN=')) return Uri.decodeComponent(pair.substring('XSRF-TOKEN='.length));
    }
    return null;
  }

  @override
  Map<String, String> sessionHeaders() => const {};

  @override
  void absorb(http.BaseResponse response) {}

  @override
  void clear() {}
}
