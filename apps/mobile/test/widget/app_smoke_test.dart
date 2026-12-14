import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicemind/app.dart';
import 'package:voicemind/core/database/app_database.dart';
import 'package:voicemind/core/providers.dart';
import 'package:voicemind/core/services/settings_controller.dart';
import 'package:voicemind/features/tasks/data/task_repository.dart';

import '../helpers/test_env.dart';

Future<(AppDatabase, ProviderContainer)> pumpApp(
  WidgetTester tester, {
  String locale = 'en',
  bool onboarded = true,
}) async {
  initTz();
  SharedPreferences.setMockInitialValues({
    'onboardingDone': onboarded,
    'authChoiceMade': onboarded,
    'locale': locale,
  });
  final prefs = await SharedPreferences.getInstance();
  final db = memoryDb();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      connectivityProvider.overrideWith((ref) => Stream.value(true)),
    ],
  );
  container.read(timezoneNameProvider.notifier).set(kZone);
  await tester.binding.setSurfaceSize(const Size(400, 860));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const VoiceMindApp(),
    ),
  );
  // Animations repeat (mic halo), so never pumpAndSettle.
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return (db, container);
}

Future<void> disposeApp(
  WidgetTester tester,
  AppDatabase db,
  ProviderContainer c,
) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  // Flush drift's zero-delay stream-cleanup timers.
  await tester.pump(const Duration(seconds: 1));
  // The in-memory database is not closed here: drift's close waits on stream
  // cleanup that never runs under the widget tester's fake clock. It is
  // garbage-collected with the test.
}

void main() {
  testWidgets('fresh install shows onboarding', (tester) async {
    final (db, c) = await pumpApp(tester, onboarded: false);
    expect(find.byType(PageView), findsOneWidget);
    await disposeApp(tester, db, c);
  });

  testWidgets('dashboard in demo mode is honest about it', (tester) async {
    final (db, c) = await pumpApp(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.textContaining('Demo'), findsWidgets);
    await disposeApp(tester, db, c);
  });

  testWidgets('tasks tab lists a stored task', (tester) async {
    final (db, c) = await pumpApp(tester);
    await c
        .read(taskRepositoryProvider)
        .create(title: 'Pay the electricity bill');
    await tester.tap(find.byIcon(Icons.check_circle_outline_rounded).first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Pay the electricity bill'), findsOneWidget);
    await disposeApp(tester, db, c);
  });

  for (final (code, rtl) in [('fr', false), ('ar', true)]) {
    testWidgets('localized UI: $code (rtl=$rtl)', (tester) async {
      final (db, c) = await pumpApp(tester, locale: code);
      final ctx = tester.element(find.byType(NavigationBar));
      expect(Localizations.localeOf(ctx).languageCode, code);
      expect(
        Directionality.of(ctx),
        rtl ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
      await disposeApp(tester, db, c);
    });
  }
}
