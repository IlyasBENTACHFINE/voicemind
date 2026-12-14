import 'package:flutter_test/flutter_test.dart';
import 'package:voicemind/core/constants/plan_limits.dart';
import 'package:voicemind/core/security/log_redactor.dart';
import 'package:voicemind/core/services/ads_service.dart';
import 'package:voicemind/core/security/secure_session_storage.dart';
import 'package:voicemind/core/security/secure_store.dart';
import 'package:voicemind/core/services/analytics_service.dart';
import 'package:voicemind/core/utils/dates.dart';
import 'package:voicemind/features/subscriptions/data/entitlement_repository.dart';

void main() {
  group('analytics privacy', () {
    test('drops content-bearing and unknown params', () {
      final out = sanitizeAnalyticsParams({
        'count': 3,
        'duration_s': 42,
        'transcript': 'call my dentist',
        'title': 'Pay rent',
        'source': 'x' * 200, // long free text is dropped even for allowed keys
        'language': 'fr',
      });
      expect(out, {'count': 3, 'duration_s': 42, 'language': 'fr'});
    });
  });

  group('log redaction', () {
    test('removes secrets and personal identifiers', () {
      const raw =
          'user a.b@example.com Authorization: Bearer abc.def '
          'apikey=sk-123 token eyJhbGciOi.eyJzdWIiOi.sig phone +212 600 112233';
      final r = LogRedactor.redact(raw);
      expect(r, isNot(contains('example.com')));
      expect(r, isNot(contains('abc.def')));
      expect(r, isNot(contains('sk-123')));
      expect(r, isNot(contains('eyJ')));
      expect(r, isNot(contains('600 112233')));
    });
  });

  group('dates', () {
    test('monthly recurrence clamps to month end', () {
      expect(
        Dates.nextOccurrence(DateTime(2027, 1, 31, 9), 'monthly'),
        DateTime(2027, 2, 28, 9),
      );
      expect(
        Dates.nextOccurrence(DateTime(2028, 2, 29), 'yearly'),
        DateTime(2029, 2, 28),
      );
    });
    test('week starts on Monday', () {
      expect(
        Dates.startOfWeek(DateTime(2026, 12, 17, 15)),
        DateTime(2026, 12, 14),
      );
    });
  });

  group('entitlements', () {
    test('free limits match the published plan', () {
      expect(PlanLimits.free.monthlyRecordings, 10);
      expect(PlanLimits.free.maxRecordingSeconds, 60);
      expect(PlanLimits.pro.monthlyRecordings, 300);
      expect(PlanLimits.pro.maxRecordingSeconds, 300);
    });
    test('remaining never negative', () {
      const e = Entitlements(
        limits: PlanLimits.free,
        recordingsUsed: 14,
        audioSecondsUsed: 0,
        source: 'server',
      );
      expect(e.recordingsLeft, 0);
      expect(e.isPro, isFalse);
    });
    test('server JSON parses plan limits', () {
      final l = PlanLimits.fromJson({
        'plan': 'pro',
        'monthly_recordings': 300,
        'max_recording_seconds': 300,
        'monthly_audio_minutes': 600,
        'cloud_sync': true,
        'pdf_export': true,
        'advanced_stats': true,
      });
      expect(l.isPro, isTrue);
      expect(l.cloudSync, isTrue);
    });
  });

  group('secure session storage', () {
    test(
      'persists, reads and removes the session via the secure store',
      () async {
        final store = MemorySecureStore();
        final s = SecureSessionStorage(store);
        expect(await s.hasAccessToken(), isFalse);
        await s.persistSession('{"access_token":"x"}');
        expect(await s.hasAccessToken(), isTrue);
        expect(await s.accessToken(), '{"access_token":"x"}');
        await s.removePersistedSession();
        expect(await store.read(SecureSessionStorage.key), isNull);
      },
    );
  });

  test('ads are prepared but never active', () {
    const ads = NoAdsService();
    expect(ads.isActive, isFalse);
    expect(ads.canShowAds(isPro: false), isFalse);
    expect(ads.canShowAds(isPro: true), isFalse);
  });
}
