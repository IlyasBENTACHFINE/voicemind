import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

import '../helpers/stt_fakes.dart';

void main() {
  late Directory tmp;
  late FakeWhisperEngine engine;

  Future<OfflineTranscriptionService> service({
    Set<WhisperModelSpec> installed = const {WhisperModelSpec.tiny},
    bool supported = true,
    int? ramMb = 4096,
  }) async => OfflineTranscriptionService(
    store: await fakeStore(tmp, installed: installed),
    engine: engine,
    tempDir: () async => tmp,
    platformSupported: () => supported,
    idleRelease: const Duration(milliseconds: 50),
    deviceRamMb: () async => ramMb,
  );

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('stt');
    engine = FakeWhisperEngine();
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  SttFailureKind? kindOf(Object e) => e is SttFailure ? e.kind : null;

  test('speech WAV → normalized 16 kHz input → cleaned transcript', () async {
    final stt = await service();
    final wav = speechLikeWav('${tmp.path}/a.wav', rate: 44100, channels: 2);
    final phases = <SttPhase>[];
    final t = await stt.transcribe(
      audioPath: wav.path,
      model: WhisperModelSpec.tiny,
      language: SpeechLanguage.fr,
      onPhase: (p, _) => phases.add(p),
    );
    expect(t.text, startsWith('Remind me'));
    expect(t.language, 'fr');
    expect(t.model, WhisperModelSpec.tiny);
    expect(phases.first, SttPhase.loadingModel);
    expect(phases.last, SttPhase.transcribing);
    final call = engine.calls.single;
    expect(call['language'], 'fr');
    expect(call['model'], endsWith('ggml-tiny.bin'));
    // Engine got the converted file, not the 44.1 kHz stereo original.
    expect(call['audio'], isNot(wav.path));
    expect(call['threads'], inInclusiveRange(1, 4));
    // Trimmed: 2 s tone + padding at 16 kHz mono 16-bit ≈ 83 KB.
    expect(call['audioBytes'] as int, lessThan(100000));
    // Temporary converted audio is cleaned up.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      tmp.listSync().whereType<Directory>().where(
        (d) => d.path.contains('stt_'),
      ),
      isEmpty,
    );
  });

  group('language settings reach the engine unchanged', () {
    // Expected whisper.cpp language code and stored transcript language.
    const cases = {
      SpeechLanguage.ar: ('ar', 'ar'),
      SpeechLanguage.darija: ('ar', 'ary'),
      SpeechLanguage.auto: ('auto', null),
      SpeechLanguage.mixed: ('auto', null),
      SpeechLanguage.en: ('en', 'en'),
      SpeechLanguage.fr: ('fr', 'fr'),
      SpeechLanguage.es: ('es', 'es'),
    };
    for (final e in cases.entries) {
      test(
        '${e.key.name} → ${e.value.$1}, never translated, no prompt',
        () async {
          final stt = await service();
          final wav = speechLikeWav('${tmp.path}/a.wav');
          final t = await stt.transcribe(
            audioPath: wav.path,
            model: WhisperModelSpec.tiny,
            language: e.key,
          );
          final call = engine.calls.single;
          expect(call['language'], e.value.$1);
          expect(call['translate'], isFalse);
          // No primer: with max_context = 0 whisper.cpp ignores it anyway,
          // and a primer with sample content could leak into transcripts.
          expect(call['prompt'], isNull);
          expect(t.language, e.value.$2);
          expect(t.requested, e.key);
        },
      );
    }
  });

  test('Arabic transcript text is returned as-is (no translation)', () async {
    final stt = await service();
    engine.text = 'غدا عندي اجتماع مع العميد مع العشرة دالصباح';
    final wav = speechLikeWav('${tmp.path}/a.wav');
    final t = await stt.transcribe(
      audioPath: wav.path,
      model: WhisperModelSpec.tiny,
      language: SpeechLanguage.darija,
    );
    expect(t.text, 'غدا عندي اجتماع مع العميد مع العشرة دالصباح');
  });

  test('large model is refused on a device with too little memory', () async {
    final stt = await service(installed: {WhisperModelSpec.small}, ramMb: 2048);
    final wav = speechLikeWav('${tmp.path}/a.wav');
    await expectLater(
      stt.transcribe(
        audioPath: wav.path,
        model: WhisperModelSpec.small,
        language: SpeechLanguage.ar,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.unsupportedDevice)),
    );
    expect(engine.calls, isEmpty);
    final ok = await service(installed: {WhisperModelSpec.small}, ramMb: 6000);
    await ok.transcribe(
      audioPath: wav.path,
      model: WhisperModelSpec.small,
      language: SpeechLanguage.ar,
    );
    expect(engine.calls.single['language'], 'ar');
  });

  test('unknown memory: large model refused, tiny/base allowed', () {
    expect(WhisperModelSpec.small.supportedOn(null), isFalse);
    expect(WhisperModelSpec.small.supportedOn(3000), isFalse);
    expect(WhisperModelSpec.small.supportedOn(3800), isTrue);
    expect(WhisperModelSpec.tiny.supportedOn(null), isTrue);
    expect(WhisperModelSpec.base.supportedOn(512), isTrue);
    expect(WhisperModelSpec.small.isLarge, isTrue);
    expect(WhisperModelSpec.base.isLarge, isFalse);
  });

  test('missing model → modelMissing (engine never called)', () async {
    final stt = await service(installed: {});
    final wav = speechLikeWav('${tmp.path}/a.wav');
    await expectLater(
      stt.transcribe(
        audioPath: wav.path,
        model: WhisperModelSpec.base,
        language: SpeechLanguage.auto,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.modelMissing)),
    );
    expect(engine.calls, isEmpty);
  });

  test('missing / empty / unreadable audio → emptyAudio', () async {
    final stt = await service();
    for (final path in [
      '${tmp.path}/nope.wav',
      (File('${tmp.path}/empty.wav')..writeAsBytesSync([])).path,
      (File(
        '${tmp.path}/junk.wav',
      )..writeAsBytesSync(wavBytes(Uint8List(0), rate: 16000, format: 6))).path,
    ]) {
      await expectLater(
        stt.transcribe(
          audioPath: path,
          model: WhisperModelSpec.tiny,
          language: SpeechLanguage.auto,
        ),
        throwsA(predicate((e) => kindOf(e!) == SttFailureKind.emptyAudio)),
        reason: path,
      );
    }
    expect(engine.calls, isEmpty);
  });

  test('silence is rejected before inference (saves battery)', () async {
    final stt = await service();
    final f = File('${tmp.path}/quiet.wav')
      ..writeAsBytesSync(wavBytes(Uint8List(16000 * 2 * 3), rate: 16000));
    await expectLater(
      stt.transcribe(
        audioPath: f.path,
        model: WhisperModelSpec.tiny,
        language: SpeechLanguage.auto,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.silence)),
    );
    expect(engine.calls, isEmpty);
  });

  test('model output that is only non-speech markers → silence', () async {
    final stt = await service();
    engine.text = ' [BLANK_AUDIO] (music) ♪ ';
    await expectLater(
      stt.transcribe(
        audioPath: speechLikeWav('${tmp.path}/a.wav').path,
        model: WhisperModelSpec.tiny,
        language: SpeechLanguage.auto,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.silence)),
    );
  });

  test(
    'unsupported platform and unloadable library → unsupportedDevice',
    () async {
      final wav = speechLikeWav('${tmp.path}/a.wav');
      final unsupported = await service(supported: false);
      await expectLater(
        unsupported.transcribe(
          audioPath: wav.path,
          model: WhisperModelSpec.tiny,
          language: SpeechLanguage.auto,
        ),
        throwsA(
          predicate((e) => kindOf(e!) == SttFailureKind.unsupportedDevice),
        ),
      );
      final stt = await service();
      engine.error = ArgumentError(
        'Failed to load dynamic library libwhisper.so: dlopen failed',
      );
      await expectLater(
        stt.transcribe(
          audioPath: wav.path,
          model: WhisperModelSpec.tiny,
          language: SpeechLanguage.auto,
        ),
        throwsA(
          predicate((e) => kindOf(e!) == SttFailureKind.unsupportedDevice),
        ),
      );
    },
  );

  test('engine error → failed; corrupt model → modelMissing', () async {
    final stt = await service();
    final wav = speechLikeWav('${tmp.path}/a.wav');
    engine.error = Exception('failed to process audio');
    await expectLater(
      stt.transcribe(
        audioPath: wav.path,
        model: WhisperModelSpec.tiny,
        language: SpeechLanguage.auto,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.failed)),
    );
    engine.error = Exception('failed to load model');
    await expectLater(
      stt.transcribe(
        audioPath: wav.path,
        model: WhisperModelSpec.tiny,
        language: SpeechLanguage.auto,
      ),
      throwsA(predicate((e) => kindOf(e!) == SttFailureKind.modelMissing)),
    );
  });

  test(
    'concurrent requests run one at a time; model released when idle',
    () async {
      final stt = await service();
      final wav = speechLikeWav('${tmp.path}/a.wav');
      final results = await Future.wait([
        for (var i = 0; i < 3; i++)
          stt.transcribe(
            audioPath: wav.path,
            model: WhisperModelSpec.tiny,
            language: SpeechLanguage.auto,
          ),
      ]);
      expect(results, hasLength(3));
      expect(engine.calls, hasLength(3));
      expect(engine.releases, 0);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(engine.releases, 1);
    },
  );

  test('thread count leaves a core free and caps at 4', () {
    expect(OfflineTranscriptionService.threadCount(1), 1);
    expect(OfflineTranscriptionService.threadCount(2), 1);
    expect(OfflineTranscriptionService.threadCount(4), 3);
    expect(OfflineTranscriptionService.threadCount(8), 4);
  });

  group('cleanTranscript', () {
    String clean(String s, [String? prompt]) =>
        OfflineTranscriptionService.cleanTranscript(s, prompt: prompt);

    test('removes non-speech tags and subtitle-credit hallucinations', () {
      expect(clean('[MUSIC] Buy milk. [BLANK_AUDIO]'), 'Buy milk.');
      expect(
        clean(
          'Appeler Karim. Sous-titres réalisés par la communauté d\'Amara.org',
        ),
        'Appeler Karim.',
      );
      expect(clean('Thanks for watching!'), '');
      expect(clean('ترجمة نانسي قنقر'), '');
      expect(clean(' ... '), '');
    });

    test('drops an echoed primer and collapses decoder loops', () {
      const p = 'Ok donc demain je dois appeler Karim.';
      expect(clean(p, p), '');
      expect(clean('Call mom. Call mom. Call mom. Call mom.'), 'Call mom.');
    });

    test('keeps Arabic, French and Spanish text intact', () {
      expect(clean('غدا اجتماع مع الفريق'), 'غدا اجتماع مع الفريق');
      expect(clean('Rendez-vous à 10h'), 'Rendez-vous à 10h');
      expect(clean('Mañana, reunión.'), 'Mañana, reunión.');
    });
  });

  group('repairHomophones ("by" heard for "buy")', () {
    String fix(String s) => OfflineTranscriptionService.repairHomophones(s);

    test('clause-initial "by" before a list becomes "buy"', () {
      expect(
        fix('Call Sarah at 5 p.m. by milk, eggs and bread.'),
        'Call Sarah at 5 p.m. Buy milk, eggs and bread.',
      );
      expect(fix('By milk and eggs'), 'Buy milk and eggs');
      expect(
        fix('I need to by apples and pears'),
        'I need to buy apples and pears',
      );
    });

    test('deadlines and ordinary "by" are untouched', () {
      for (final s in [
        'Finish the report by Friday and send it.',
        'Submit it by 5 and call me.',
        'Done. By the way, call mom and dad.',
        'Pay by card and cash.',
        'Written by Sarah, edited by Tom and Ann.',
        'By tomorrow, book flights and hotel.',
      ]) {
        expect(fix(s), s, reason: s);
      }
    });
  });
}
