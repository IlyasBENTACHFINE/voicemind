import 'package:flutter/foundation.dart';

/// Redacts sensitive values before anything is logged or sent to crash
/// reporting. Transcripts, titles and notes must never reach logs.
abstract final class LogRedactor {
  static final _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');
  static final _jwt = RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+');
  static final _bearer = RegExp(r'(Bearer\s+)[\w.\-]+', caseSensitive: false);
  static final _key = RegExp(
    r'((?:api[_-]?key|apikey|token|secret|password|authorization)["\s:=]+)[^\s",}]+',
    caseSensitive: false,
  );
  static final _phone = RegExp(r'\+?\d[\d\s().-]{7,}\d');

  static String redact(String input) => input
      .replaceAll(_jwt, '[jwt]')
      .replaceAllMapped(_bearer, (m) => '${m[1]}[redacted]')
      .replaceAllMapped(_key, (m) => '${m[1]}[redacted]')
      .replaceAll(_email, '[email]')
      .replaceAll(_phone, '[phone]');

  /// Debug-only logging with redaction. No-op in release builds.
  static void log(String message) {
    if (kDebugMode) debugPrint('[VoiceMind] ${redact(message)}');
  }
}
