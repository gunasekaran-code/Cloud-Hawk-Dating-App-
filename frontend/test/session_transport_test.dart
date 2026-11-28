import 'package:amour/services/api/session_transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

http.Response _withCookies(String setCookie) => http.Response('{}', 200, headers: {'set-cookie': setCookie});

void main() {
  test('stores the session and CSRF cookies the PHP backend sets', () {
    final t = SessionTransport();
    // How package:http presents two Set-Cookie headers with "expires=…" dates (which contain commas).
    t.absorb(_withCookies(
        'DATINGSESSID=abc123; expires=Sat, 13 Dec 2026 10:00:00 GMT; Max-Age=2592000; path=/; HttpOnly; SameSite=Strict,'
        'XSRF-TOKEN=f00d; expires=Sat, 13 Dec 2026 10:00:00 GMT; Max-Age=2592000; path=/; SameSite=Strict'));

    expect(t.xsrfToken, 'f00d');
    expect(t.sessionHeaders()['Cookie'], 'DATINGSESSID=abc123; XSRF-TOKEN=f00d');
  });

  test('replaces rotated cookies and drops deleted ones', () {
    final t = SessionTransport()
      ..absorb(_withCookies('DATINGSESSID=old; path=/,XSRF-TOKEN=t1; path=/'))
      ..absorb(_withCookies('DATINGSESSID=new; path=/,XSRF-TOKEN=deleted; Max-Age=0; path=/'));

    expect(t.xsrfToken, isNull);
    expect(t.sessionHeaders()['Cookie'], 'DATINGSESSID=new');

    t.clear();
    expect(t.sessionHeaders(), isEmpty);
  });
}
