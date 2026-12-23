/// The one refusal type the backend throws. Clients catch this directly
/// and read [message] / [field]; there is no JSON envelope to decode
/// in embedded mode.
library;

class ApiFailure implements Exception {
  const ApiFailure(this.statusCode, this.message, {this.field, this.cause});

  /// HTTP-style status code (400 refusal, 409 conflict, ...).
  final int statusCode;

  /// Human-readable reason, safe to show in the UI.
  final String message;

  /// The input field the refusal refers to, when applicable.
  final String? field;

  /// The original error when this failure wraps an unexpected
  /// backend-side exception (see `ContractGuardBackend` in the
  /// infrastructure layer). Never shown in the UI — for logs and
  /// debugging only.
  final Object? cause;

  @override
  String toString() =>
      'ApiFailure($statusCode: $message${field != null ? ', field: $field' : ''}${cause != null ? ', cause: $cause' : ''})';
}
