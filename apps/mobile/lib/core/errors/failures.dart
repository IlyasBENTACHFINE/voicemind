/// Typed failures surfaced to the presentation layer. Messages are
/// developer-facing; UI maps [kind] to localized strings.
enum FailureKind {
  offline,
  quotaExceeded,
  recordingTooLong,
  unauthorized,
  serviceDisabled,
  invalidResponse,
  timeout,
  server,
  notConfigured,
  unknown,
}

class AppFailure implements Exception {
  const AppFailure(this.kind, [this.message = '']);

  final FailureKind kind;
  final String message;

  bool get isRetryable =>
      kind == FailureKind.offline ||
      kind == FailureKind.timeout ||
      kind == FailureKind.server;

  @override
  String toString() =>
      'AppFailure($kind${message.isEmpty ? '' : ': $message'})';
}
