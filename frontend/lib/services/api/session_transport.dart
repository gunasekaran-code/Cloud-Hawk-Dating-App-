import 'package:http/http.dart' as http;
import 'session_transport_io.dart' if (dart.library.js_interop) 'session_transport_web.dart' as impl;

/// Keeps the backend session alive across requests.
///
/// The backend identifies the member by a session cookie and protects every
/// POST/PUT/DELETE with a CSRF token: it sets an `XSRF-TOKEN` cookie that must be
/// echoed back in the `X-XSRF-TOKEN` header.
/// - Mobile/desktop: there is no browser, so cookies are stored and sent by hand.
/// - Web: the browser stores the cookies; we only read the token for the header.
abstract class SessionTransport {
  factory SessionTransport() => impl.createTransport();

  http.Client get client;

  /// The current CSRF token, or null before the first response from the backend.
  String? get xsrfToken;

  /// Extra headers carrying the session (the `Cookie` header on mobile).
  Map<String, String> sessionHeaders();

  /// Remembers cookies the backend set in [response].
  void absorb(http.BaseResponse response);

  /// Forgets the session (after sign-out).
  void clear();
}
