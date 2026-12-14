import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/core/database/app_database.dart';

const kZone = 'Africa/Casablanca';
bool _tzReady = false;

void initTz() {
  if (_tzReady) return;
  tzdata.initializeTimeZones();
  _tzReady = true;
}

/// Monday 2026-12-14 09:30 in [kZone] — the reference used across tests.
tz.TZDateTime refNow([String zone = kZone]) {
  initTz();
  return tz.TZDateTime(tz.getLocation(zone), 2026, 12, 14, 9, 30);
}

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Mutable clock for repositories.
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
}
