/// An API call that failed. The backend answers errors as
/// `{"error": "message", "fields": {"email": "…"}}`.
class ApiException implements Exception {
  /// HTTP status, or null when the server could not be reached.
  final int? statusCode;

  /// The server's message, or null when it sent none (network error, non-JSON reply).
  final String? message;

  /// Per-field errors keyed by the backend field name (`email`, `password`, `full_name`, …).
  final Map<String, String> fields;

  const ApiException({this.statusCode, this.message, this.fields = const {}});

  const ApiException.network() : this();

  bool get isNetwork => statusCode == null;

  @override
  String toString() => 'ApiException($statusCode, $message, $fields)';
}
