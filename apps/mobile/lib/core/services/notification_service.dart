import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../security/log_redactor.dart';

/// Local notification scheduling for reminders. Works fully offline.
abstract class NotificationService {
  Future<void> init();
  Future<bool> areEnabled();
  Future<bool> requestPermission();
  Future<void> schedule({
    required int id,
    required String title,
    required tz.TZDateTime at,
    String? recurrence,
  });
  Future<void> cancel(int id);
  Future<void> cancelAll();
}

class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'reminders',
    'Reminders',
    channelDescription: 'VoiceMind reminders',
    importance: Importance.high,
    priority: Priority.high,
  );

  @override
  Future<void> init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> areEnabled() async {
    await init();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    if (Platform.isIOS) {
      final s = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return s?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true, badge: true) ??
          false;
    }
    return false;
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required tz.TZDateTime at,
    String? recurrence,
  }) async {
    await init();
    final match = switch (recurrence) {
      'daily' => DateTimeComponents.time,
      'weekly' => DateTimeComponents.dayOfWeekAndTime,
      'monthly' => DateTimeComponents.dayOfMonthAndTime,
      'yearly' => DateTimeComponents.dateAndTime,
      _ => null,
    };
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: null,
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: _channel,
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact scheduling avoids the SCHEDULE_EXACT_ALARM permission,
        // which Google Play restricts to alarm/calendar apps.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: match,
      );
    } catch (e) {
      LogRedactor.log('notification schedule failed: $e');
      rethrow;
    }
  }

  @override
  Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}

/// In-memory implementation for tests and unsupported platforms.
class FakeNotificationService implements NotificationService {
  final scheduled = <int, (String, tz.TZDateTime, String?)>{};
  bool enabled = true;

  @override
  Future<void> init() async {}
  @override
  Future<bool> areEnabled() async => enabled;
  @override
  Future<bool> requestPermission() async => enabled = true;
  @override
  Future<void> schedule({
    required int id,
    required String title,
    required tz.TZDateTime at,
    String? recurrence,
  }) async => scheduled[id] = (title, at, recurrence);
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
  @override
  Future<void> cancelAll() async => scheduled.clear();
}
