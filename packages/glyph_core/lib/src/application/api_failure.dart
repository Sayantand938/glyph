/// The one refusal type the backend throws. Clients catch this directly
/// and read [message] / [field]; there is no JSON envelope to decode
/// in embedded mode.
library;

class ApiFailure implements Exception {
  const ApiFailure(this.statusCode, this.message, {this.field});

  /// HTTP-style status code (400 refusal, 409 conflict, ...).
  final int statusCode;

  /// Human-readable reason, safe to show in the UI.
  final String message;

  /// The input field the refusal refers to, when applicable.
  final String? field;

  @override
  String toString() =>
      'ApiFailure($statusCode: $message${field != null ? ', field: $field' : ''})';
}
