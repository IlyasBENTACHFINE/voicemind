// Integration tests against the REAL whisper.cpp library and REAL models.
// Nothing here is mocked: audio → PCM conversion → whisper.cpp → cleanup →
// the app's offline parser.
//
// Requirements (see TESTING.md, "Offline speech-to-text"):
//   VOICEMIND_WHISPER_MODELS  directory containing ggml-tiny.bin and/or
//                             ggml-base.bin (official whisper.cpp files)
//   LD_LIBRARY_PATH           (Linux) must contain libwhisper_ggml.so built
//                             by scripts/build_whisper_host.sh
//   WHISPER_GGML_LIB          (macOS) path to the built libwhisper_ggml.dylib
// Without them every test is skipped, so `flutter test` stays green on
// machines without the native library.
@Tags(['native'])
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/features/ai_processing/data/capture_processor.dart';
import 'package:voicemind/features/ai_processing/data/cloud_ai_client.dart';
import 'package:voicemind/features/ai_processing/data/local_rule_parser.dart';
import 'package:voicemind/features/recording/data/capture_repository.dart';
import 'package:voicemind/features/transcription/data/transcription_providers.dart';
import 'package:voicemind/features/ai_processing/domain/extraction_models.dart';
import 'package:voicemind/features/transcription/data/model_store.dart';
import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';
import 'package:voicemind/features/transcription/data/pcm_audio.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

import '../helpers/test_env.dart' show memoryDb;

final _modelsDir = Platform.environment['VOICEMIND_WHISPER_MODELS'];

/// Any attempt to open a network connection fails the test.
class _NoNetwork extends HttpOverrides {
  int attempts = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('network access attempted during offline test');
  }
}

/// Cloud client of a build with no backend: must never be called.
class _NoCloud implements CloudAiClient {
  @override
  bool get isAvailable => false;
  @override
  dynamic noSuchMethod(Invocation i) =>
      throw StateError('cloud called: ${i.memberName}');
}

/// Optional: a folder of `<id>.wav` + `<id>.kw` (keywords separated by |)
/// recordings for an accuracy report (build/stt_eval_report.json). The
/// language is taken from the id prefix (en/fr/es/ar/ary/mix).
final _evalDir = Platform.environment['VOICEMIND_STT_EVAL_DIR'];

String? _skip(WhisperModelSpec m) {
  if (_modelsDir == null) return 'VOICEMIND_WHISPER_MODELS not set';
  if (!File('$_modelsDir/${m.fileName}').existsSync()) {
    return '${m.fileName} not in $_modelsDir';
  }
  return null;
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ');

void main() {
  late Directory root;
  late ModelStore store;
  late OfflineTranscriptionService stt;
  final fixtures = '${Directory.current.path}/test/fixtures/speech';

  setUpAll(() async {
    // Apple builds resolve whisper symbols from the process: load the
    // host-built library first (scripts/build_whisper_host.sh).
    final lib = Platform.environment['WHISPER_GGML_LIB'];
    if (Platform.isMacOS && lib != null) DynamicLibrary.open(lib);
    tzdata.initializeTimeZones();
    root = await Directory.systemTemp.createTemp('vm_native_');
    store = ModelStore(baseDir: () async => root);
    stt = OfflineTranscriptionService(
      store: store,
      engine: WhisperGgmlEngine(),
      tempDir: () async => root,
    );
    for (final m in WhisperModelSpec.values) {
      if (_skip(m) == null) {
        await store.importFile(m, File('$_modelsDir/${m.fileName}'));
      }
    }
  });

  tearDownAll(() async {
    await stt.releaseModel();
    await root.delete(recursive: true);
  });

  Future<OfflineTranscript> run(
    String file,
    WhisperModelSpec m,
    SpeechLanguage lang,
  ) async {
    final phases = <SttPhase>[];
    final t = await stt.transcribe(
      audioPath: '$fixtures/$file',
      model: m,
      language: lang,
      onPhase: (p, _) => phases.add(p),
    );
    expect(phases.first, SttPhase.loadingModel);
    expect(phases, contains(SttPhase.transcribing));
    // ignore: avoid_print
    print(
      '[${m.id}/${lang.name}] ${t.elapsed.inMilliseconds} ms '
      'for ${t.audioMs} ms audio: ${t.text}',
    );
    return t;
  }

  group('whisper tiny (multilingual)', () {
    const m = WhisperModelSpec.tiny;

    test('ACCEPTANCE: airplane mode — recorded WAV → real whisper.cpp → '
        'editable transcript → offline parser → items ready for review, '
        'with zero network access', () async {
      final net = _NoNetwork();
      await HttpOverrides.runWithHttpOverrides(() async {
        final db = memoryDb();
        final captures = CaptureRepository(db, DateTime.now);
        final audio = File('${root.path}/capture.wav');
        await File('$fixtures/en.wav').copy(audio.path);
        final id = await captures.create(
          inputType: 'voice',
          timezone: 'UTC',
          audioPath: audio.path,
          durationMs: 5000,
        );
        final processor = CaptureProcessor(
          captures: captures,
          cloud: _NoCloud(),
          offline: stt,
          sttPrefs: () => const SttPrefs(
            engine: TranscriptionEngine.offline,
            model: m,
            language: SpeechLanguage.auto,
            cloudAvailable: false,
          ),
          isOnline: () => false,
          retainAudio: () => false,
          now: () => tz.TZDateTime.now(tz.UTC),
          locale: () => 'en',
        );
        final first = await processor.process(id).toList();
        final ready = first.last as TranscriptReadyUpdate;
        // ignore: avoid_print
        print('[acceptance] transcript: ${ready.transcript.text}');
        expect(_norm(ready.transcript.text), contains('call sarah'));
        // Kept until the transcript is confirmed, so the user can re-run it
        // in another language.
        expect(audio.existsSync(), isTrue, reason: 'kept for re-transcribe');

        final second = await processor
            .reprocessWithTranscript(id, ready.transcript.text)
            .toList();
        expect(second.last, isA<ReadyUpdate>());
        final c = (await captures.byId(id))!;
        expect(c.status, CaptureStatus.review);
        expect(audio.existsSync(), isFalse, reason: 'raw audio deleted');
        // ignore: avoid_print
        print('[acceptance] extraction: ${c.extractionJson}');
        expect(c.extractionJson, contains('shopping_list'));
        expect(c.extractionJson, contains('Sarah'));
        await db.close();
      }, net);
      expect(net.attempts, 0);
    }, skip: _skip(m));

    test('English → transcript → offline parser items', () async {
      final t = await run('en.wav', m, SpeechLanguage.auto);
      final n = _norm(t.text);
      expect(n, contains('call sarah tomorrow'));
      final now = tz.TZDateTime(tz.getLocation('UTC'), 2026, 12, 14, 9);
      final r = LocalRuleParser(timezone: 'UTC').parse(t.text, now: now);
      expect(r.items.map((i) => i.type), contains(ItemType.shoppingList));
      expect(
        r.items.any(
          (i) => i.type == ItemType.reminder || i.type == ItemType.task,
        ),
        isTrue,
      );
    }, skip: _skip(m));

    test('French', () async {
      final t = await run('fr.wav', m, SpeechLanguage.fr);
      final n = _norm(t.text);
      expect(n, contains('dentiste'));
    }, skip: _skip(m));

    test('Spanish', () async {
      final t = await run('es.wav', m, SpeechLanguage.es);
      final n = _norm(t.text);
      expect(n, contains('equipo'));
    }, skip: _skip(m));

    test('silence is rejected before inference', () async {
      final f = File('${root.path}/silence.wav');
      await f.writeAsBytes(PcmAudio.encodeWav16(Float32List(16000 * 3), 16000));
      await expectLater(
        stt.transcribe(
          audioPath: f.path,
          model: m,
          language: SpeechLanguage.auto,
        ),
        throwsA(
          isA<SttFailure>().having(
            (e) => e.kind,
            'kind',
            SttFailureKind.silence,
          ),
        ),
      );
    }, skip: _skip(m));
  });

  group('whisper base (multilingual)', () {
    const m = WhisperModelSpec.base;

    test('English', () async {
      final t = await run('en.wav', m, SpeechLanguage.en);
      expect(_norm(t.text), contains('milk'));
    }, skip: _skip(m));

    test('Arabic (Modern Standard, synthetic voice)', () async {
      final t = await run('ar.wav', m, SpeechLanguage.ar);
      // Arabic script must come back; exact words vary with a robotic TTS.
      expect(RegExp(r'[؀-ۿ]').hasMatch(t.text), isTrue);
    }, skip: _skip(m));

    test('French with automatic language detection', () async {
      final t = await run('fr.wav', m, SpeechLanguage.auto);
      expect(_norm(t.text), contains('rendez vous chez le dentiste'));
    }, skip: _skip(m));
  });

  group('keyword-recall evaluation (optional)', () {
    test('report', () async {
      final langs = {
        'en': SpeechLanguage.en,
        'fr': SpeechLanguage.fr,
        'es': SpeechLanguage.es,
        'ar': SpeechLanguage.ar,
        'ary': SpeechLanguage.darija,
        'mix': SpeechLanguage.mixed,
      };
      final cases =
          Directory(_evalDir!)
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.wav'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      final rows = <Map<String, Object?>>[];
      final summary = <String, List<double>>{};
      for (final m in WhisperModelSpec.values.where((m) => _skip(m) == null)) {
        for (final f in cases) {
          final id = f.uri.pathSegments.last.replaceAll('.wav', '');
          final prefix = RegExp(r'^[a-z]+').firstMatch(id)![0]!;
          final kws = File(f.path.replaceAll('.wav', '.kw'))
              .readAsStringSync()
              .trim()
              .split('|');
          for (final lang in [langs[prefix]!, SpeechLanguage.auto]) {
            final t = await stt.transcribe(
              audioPath: f.path,
              model: m,
              language: lang,
            );
            final n = _norm(t.text);
            final hit = kws.where((k) => n.contains(_norm(k).trim())).length;
            final recall = hit / kws.length;
            final key =
                '${m.id}/${lang == SpeechLanguage.auto ? 'auto' : 'explicit'}/$prefix';
            (summary[key] ??= []).add(recall);
            rows.add({
              'model': m.id,
              'case': id,
              'language': lang.name,
              'recall': recall,
              'rtf': t.elapsed.inMilliseconds / t.audioMs,
              'text': t.text,
            });
          }
        }
      }
      final avg = {
        for (final e in summary.entries)
          e.key: e.value.reduce((a, b) => a + b) / e.value.length,
      };
      // ignore: avoid_print
      print(const JsonEncoder.withIndent('  ').convert(avg));
      File('build/stt_eval_report.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          const JsonEncoder.withIndent('  ')
              .convert({'summary': avg, 'rows': rows}),
        );
    }, skip: _evalDir == null ? 'VOICEMIND_STT_EVAL_DIR not set' : null);
  });
}
