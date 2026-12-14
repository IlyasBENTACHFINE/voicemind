import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'config/app_config.dart';
import 'database/app_database.dart';
import 'services/analytics_service.dart';
import 'services/notification_service.dart';

/// Root providers. Every one is overridable so tests and demo builds can
/// swap in local/in-memory implementations.

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.demo);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final analyticsProvider = Provider<AnalyticsService>(
  (ref) => NoopAnalyticsService(),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => FakeNotificationService(),
);

/// The user's IANA timezone (e.g. `Africa/Casablanca`), detected at startup
/// and refreshed on resume so timezone changes while travelling are honored.
final timezoneNameProvider = StateTimezone.provider;

class StateTimezone extends Notifier<String> {
  static final provider = NotifierProvider<StateTimezone, String>(
    StateTimezone.new,
  );

  @override
  String build() => 'UTC';

  void set(String name) {
    try {
      tz.getLocation(name);
      state = name;
    } catch (_) {
      state = 'UTC';
    }
  }
}

/// Injectable clock so tests never depend on the real current date.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Current instant expressed in the user's timezone.
final nowInZoneProvider = Provider<tz.TZDateTime Function()>((ref) {
  final clock = ref.watch(clockProvider);
  final zone = ref.watch(timezoneNameProvider);
  return () => tz.TZDateTime.from(clock(), tz.getLocation(zone));
});

/// Online/offline status. `true` when any network interface is available.
/// This is a hint only: actual requests still handle failures.
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  bool online(List<ConnectivityResult> r) =>
      r.any((e) => e != ConnectivityResult.none);
  try {
    yield online(await c.checkConnectivity());
  } catch (_) {
    yield true;
  }
  yield* c.onConnectivityChanged.map(online);
});

final isOnlineProvider = Provider<bool>(
  (ref) => ref.watch(connectivityProvider).value ?? true,
);
