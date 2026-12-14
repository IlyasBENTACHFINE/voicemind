import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:timezone/data/latest.dart' as tzdata;

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/providers.dart';
import 'core/security/log_redactor.dart';
import 'core/security/secure_session_storage.dart';
import 'core/security/secure_store.dart';
import 'core/services/analytics_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/settings_controller.dart';
import 'core/legal/third_party_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerThirdPartyLicenses();
  final config = AppConfig.fromEnvironment();

  tzdata.initializeTimeZones();
  var zone = 'UTC';
  try {
    zone = (await FlutterTimezone.getLocalTimezone()).identifier;
  } catch (e) {
    LogRedactor.log('timezone detection failed: $e');
  }

  final prefs = await SharedPreferences.getInstance();

  if (config.hasBackend) {
    await sb.Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
      authOptions: const sb.FlutterAuthClientOptions(
        localStorage: SecureSessionStorage(PlatformSecureStore()),
      ),
    );
  }

  AnalyticsService analytics = NoopAnalyticsService();
  if (config.firebaseEnabled) {
    try {
      // Requires google-services.json / GoogleService-Info.plist (not in repo).
      await Firebase.initializeApp();
      final optIn = prefs.getBool('analyticsEnabled') ?? false;
      analytics = FirebaseAnalyticsService(optIn);
      await analytics.setEnabled(optIn);
      FlutterError.onError = (d) {
        FirebaseCrashlytics.instance.recordFlutterError(d);
      };
      PlatformDispatcher.instance.onError = (e, s) {
        unawaited(analytics.recordError(e, s));
        return true;
      };
    } catch (e) {
      LogRedactor.log('Firebase init skipped: $e');
    }
  }

  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      sharedPreferencesProvider.overrideWithValue(prefs),
      analyticsProvider.overrideWithValue(analytics),
      notificationServiceProvider.overrideWithValue(
        kIsWeb ? FakeNotificationService() : LocalNotificationService(),
      ),
    ],
  );
  container.read(timezoneNameProvider.notifier).set(zone);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const VoiceMindApp(),
    ),
  );
}
