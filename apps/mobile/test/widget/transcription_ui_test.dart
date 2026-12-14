import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voicemind/app.dart';
import 'package:voicemind/core/providers.dart';
import 'package:voicemind/core/routing/app_router.dart';
import 'package:voicemind/core/services/settings_controller.dart';
import 'package:voicemind/features/ai_processing/data/capture_processor.dart';
import 'package:voicemind/features/transcription/data/model_store.dart';
import 'package:voicemind/features/transcription/data/transcription_providers.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

import '../helpers/test_env.dart';

/// No file IO (the widget tester's fake clock never completes real IO).
class MemModelStore extends ModelStore {
  MemModelStore(this.installed) : super(baseDir: () async => Directory('/'));
  final Set<WhisperModelSpec> installed;
  @override
  Future<bool> isInstalled(WhisperModelSpec m) async => installed.contains(m);
  @override
  Future<int> partialBytes(WhisperModelSpec m) async => 0;
  @override
  Future<int> installedBytes() async =>
      installed.fold<int>(0, (a, m) => a + m.sizeBytes);
}

class FakeProcessor implements CaptureProcessor {
  FakeProcessor(this.first);
  final List<ProcessingUpdate> first;
  final reprocessed = <String>[];

  @override
  Stream<ProcessingUpdate> process(String id, {bool forceLocal = false}) =>
      Stream.fromIterable(first);

  @override
  Stream<ProcessingUpdate> reprocessWithTranscript(
    String id,
    String transcript, {
    bool forceLocal = false,
  }) {
    reprocessed.add(transcript);
    return Stream.fromIterable(const [StageUpdate(ProcStage.organizing)]);
  }

  @override
  Future<int> processPending() async => 0;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<ProviderContainer> pump(
  WidgetTester tester, {
  required String location,
  String locale = 'en',
  Set<WhisperModelSpec> installed = const {WhisperModelSpec.tiny},
  CaptureProcessor? processor,
}) async {
  initTz();
  SharedPreferences.setMockInitialValues({
    'onboardingDone': true,
    'authChoiceMade': true,
    'locale': locale,
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(memoryDb()),
      connectivityProvider.overrideWith((ref) => Stream.value(false)),
      modelStoreProvider.overrideWithValue(MemModelStore(installed)),
      ?(processor == null
          ? null
          : captureProcessorProvider.overrideWithValue(processor)),
    ],
  );
  container.read(timezoneNameProvider.notifier).set(kZone);
  await tester.binding.setSurfaceSize(const Size(420, 1400));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const VoiceMindApp(),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  container.read(routerProvider).go(location);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return container;
}

Future<void> dispose(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('settings: demo build defaults to on-device, cloud disabled, '
      'model states shown', (tester) async {
    final c = await pump(tester, location: Routes.transcriptionSettings);
    expect(find.text('On this device (offline)'), findsOneWidget);
    expect(
      find.text('Not available in this build (no server configured).'),
      findsOneWidget,
    );
    expect(c.read(sttPrefsProvider).engine, TranscriptionEngine.offline);
    expect(find.text('Tiny · fastest'), findsOneWidget);
    expect(find.text('Base · more accurate'), findsOneWidget);
    expect(find.text('In use'), findsOneWidget); // tiny installed + selected
    expect(find.text('Not downloaded'), findsOneWidget); // base
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Automatic language detection'), findsOneWidget);
    await dispose(tester, c);
  });

  testWidgets('settings: turning off auto-detect exposes languages; Darija '
      'is flagged experimental', (tester) async {
    final c = await pump(tester, location: Routes.transcriptionSettings);
    await tester.tap(find.text('Automatic language detection'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.read(sttPrefsProvider).language, SpeechLanguage.en);
    expect(find.text('Français'), findsWidgets);
    expect(find.text('Moroccan Darija (experimental)'), findsOneWidget);
    await tester.tap(find.text('Moroccan Darija (experimental)'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.read(sttPrefsProvider).language, SpeechLanguage.darija);
    expect(find.textContaining('Experimental: Whisper'), findsOneWidget);
    await tester.ensureVisible(find.text('Use'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Use'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.read(sttPrefsProvider).model, WhisperModelSpec.base);
    await dispose(tester, c);
  });

  testWidgets('settings: download asks for consent first', (tester) async {
    final c = await pump(tester, location: Routes.transcriptionSettings);
    await tester.tap(find.text('Download'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Download speech model?'), findsOneWidget);
    expect(find.textContaining('(141 MB)'), findsOneWidget);
    expect(find.textContaining('never uploaded'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      c.read(modelInstallProvider)[WhisperModelSpec.base]!.status,
      isNot(ModelStatus.downloading),
    );
    await dispose(tester, c);
  });

  testWidgets('settings screen renders in Arabic (RTL)', (tester) async {
    final c = await pump(
      tester,
      location: Routes.transcriptionSettings,
      locale: 'ar',
    );
    expect(find.text('على هذا الجهاز (دون اتصال)'), findsOneWidget);
    expect(find.text('الكشف التلقائي عن اللغة'), findsOneWidget);
    final dir = Directionality.of(
      tester.element(find.text('الكشف التلقائي عن اللغة')),
    );
    expect(dir, TextDirection.rtl);
    await dispose(tester, c);
  });

  testWidgets('processing: on-device transcript is editable and organizing '
      'uses the edited text', (tester) async {
    final proc = FakeProcessor([
      const StageUpdate(ProcStage.loadingModel),
      const StageUpdate(ProcStage.transcribing, progress: 0.5),
      const TranscriptReadyUpdate(
        OfflineTranscript(
          text: 'Remind me to call Sarah tomorrow',
          language: 'en',
          model: WhisperModelSpec.tiny,
          audioMs: 3000,
          elapsed: Duration(milliseconds: 900),
        ),
      ),
    ]);
    final c = await pump(
      tester,
      location: Routes.process('x'),
      processor: proc,
    );
    expect(find.text('Check your transcript'), findsOneWidget);
    expect(find.text('Whisper tiny · 0.9 s'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('transcriptField')),
      'Remind me to call Sarah tomorrow at 6',
    );
    await tester.tap(find.text('Organize'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(proc.reprocessed.single, 'Remind me to call Sarah tomorrow at 6');
    expect(find.text('Organizing your thoughts'), findsOneWidget);
    expect(find.text('Loading speech model'), findsOneWidget);
    await dispose(tester, c);
  });

  testWidgets('processing: missing model offers download and manual typing', (
    tester,
  ) async {
    final proc = FakeProcessor([
      const StageUpdate(ProcStage.loadingModel),
      const SttProblemUpdate(
        SttFailureKind.modelMissing,
        WhisperModelSpec.tiny,
      ),
    ]);
    final c = await pump(
      tester,
      location: Routes.process('x'),
      processor: proc,
      installed: {},
    );
    expect(find.textContaining("isn't installed yet"), findsOneWidget);
    expect(find.text('Download model'), findsOneWidget);
    await tester.tap(find.text('Type it instead'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TextField), findsOneWidget);
    expect(
      find.text('You can always type instead of speaking.'),
      findsOneWidget,
    );
    await dispose(tester, c);
  });

  testWidgets('processing: silence explains and offers to record again', (
    tester,
  ) async {
    final proc = FakeProcessor([
      const SttProblemUpdate(SttFailureKind.silence, WhisperModelSpec.tiny),
    ]);
    final c = await pump(
      tester,
      location: Routes.process('x'),
      processor: proc,
    );
    expect(find.textContaining("didn't hear any speech"), findsOneWidget);
    expect(find.text('Record again'), findsOneWidget);
    expect(find.text('Type it instead'), findsOneWidget);
    await dispose(tester, c);
  });

  test('router knows the transcription settings route', () {
    expect(Routes.transcriptionSettings, '/settings/transcription');
    expect(GoRouter, isNotNull);
  });
}
