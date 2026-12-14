import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../security/log_redactor.dart';

/// Privacy-conscious analytics. Only whitelisted event names with
/// non-content parameters (counts, durations, enums) are allowed. Never pass
/// transcripts, titles, notes, emails or free text.
abstract class AnalyticsService {
  Future<void> setEnabled(bool enabled);
  Future<void> log(
    AnalyticsEvent event, [
    Map<String, Object> params = const {},
  ]);
  Future<void> recordError(Object error, StackTrace? stack);
}

enum AnalyticsEvent {
  onboardingCompleted,
  captureStarted,
  captureCompleted,
  captureProcessed,
  itemsApproved,
  manualInputUsed,
  paywallViewed,
  purchaseStarted,
  purchaseCompleted,
  restoreTapped,
  exportRequested,
  syncCompleted,
}

/// Allowed parameter keys; anything else is dropped.
const _allowedParams = {
  'count',
  'duration_s',
  'source',
  'plan',
  'language',
  'item_types',
  'format',
  'result',
};

Map<String, Object> sanitizeAnalyticsParams(Map<String, Object> params) => {
  for (final e in params.entries)
    if (_allowedParams.contains(e.key) &&
        (e.value is num ||
            (e.value is String && (e.value as String).length <= 40)))
      e.key: e.value,
};

class NoopAnalyticsService implements AnalyticsService {
  @override
  Future<void> log(
    AnalyticsEvent event, [
    Map<String, Object> params = const {},
  ]) async {
    LogRedactor.log(
      'analytics(${event.name}) ${sanitizeAnalyticsParams(params)}',
    );
  }

  @override
  Future<void> recordError(Object error, StackTrace? stack) async {
    LogRedactor.log('error: $error');
  }

  @override
  Future<void> setEnabled(bool enabled) async {}
}

/// Firebase adapter. Active only when `FIREBASE_ENABLED=true` and Firebase
/// was initialized with real platform config (see docs/deployment).
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(this._enabled);

  bool _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      enabled && !kDebugMode,
    );
  }

  @override
  Future<void> log(
    AnalyticsEvent event, [
    Map<String, Object> params = const {},
  ]) async {
    if (!_enabled) return;
    await FirebaseAnalytics.instance.logEvent(
      name: _snake(event.name),
      parameters: sanitizeAnalyticsParams(params),
    );
  }

  @override
  Future<void> recordError(Object error, StackTrace? stack) async {
    if (!_enabled) return;
    await FirebaseCrashlytics.instance.recordError(
      LogRedactor.redact(error.toString()),
      stack,
    );
  }

  static String _snake(String s) =>
      s.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}
