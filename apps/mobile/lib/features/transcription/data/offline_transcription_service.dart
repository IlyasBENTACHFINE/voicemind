import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:whisper_ggml/whisper_ggml.dart' as wg;

import '../../../core/security/log_redactor.dart';
import '../domain/transcription_models.dart';
import 'device_memory.dart';
import 'model_store.dart';
import 'pcm_audio.dart';

/// Minimal surface of the native engine so the service can be unit-tested
/// with a fake and run against the real whisper.cpp library in
/// integration tests.
abstract class WhisperEngine {
  /// Transcribes a 16 kHz mono 16-bit WAV (or, for compressed input, any
  /// file the plugin's converter understands). Returns the raw text.
  ///
  /// [language] is a whisper.cpp code (`ar`, `fr`, ...) or `auto`.
  /// [translate] must stay false for VoiceMind: the transcript has to be in
  /// the spoken language. It is part of the interface so tests can assert
  /// what reaches the engine.
  Future<String> transcribe({
    required String audioPath,
    required String modelPath,
    required String language,
    bool translate = false,
    String? initialPrompt,
    required int threads,
    void Function(int percent)? onProgress,
  });

  /// Frees the model kept resident between transcriptions.
  Future<void> release();
}

/// whisper.cpp through the `whisper_ggml` FFI plugin. Inference runs in a
/// background isolate inside the plugin (`Isolate.run`), never on the UI
/// thread; progress arrives through a native listener callback.
///
/// Parameters were checked against the plugin's native code (whisper_ggml
/// 2.14.1, whisper.cpp 1.9.5) on Android and iOS: `is_translate`,
/// `language`, `initial_prompt`, `no_context`, `max_context` and
/// `suppress_non_speech_tokens` are read and applied. Decoding is greedy
/// with whisper.cpp's temperature fallback (0 → +0.2 steps when the
/// compression-ratio / log-prob checks fail), which is what rejects
/// looping output. The plugin does not expose beam size, temperature or
/// thresholds (`no_fallback` is parsed but never applied), so they are
/// left at whisper.cpp's defaults.
class WhisperGgmlEngine implements WhisperEngine {
  @override
  Future<String> transcribe({
    required String audioPath,
    required String modelPath,
    required String language,
    bool translate = false,
    String? initialPrompt,
    required int threads,
    void Function(int percent)? onProgress,
  }) async {
    final res = await const wg.Whisper(model: wg.WhisperModel.tiny).transcribe(
      transcribeRequest: wg.TranscribeRequest(
        audio: audioPath,
        // Never translate: the transcript stays in the spoken language.
        isTranslate: translate,
        // `ar` for Arabic and Darija; `auto` only when the user chose
        // automatic detection.
        language: language,
        threads: threads,
        isNoTimestamps: true,
        initialPrompt: initialPrompt,
        // Each recording is independent: no carry-over between 30 s
        // windows stops one hallucinated phrase from repeating. Note that
        // with 0 whisper.cpp also ignores any initial prompt.
        maxContext: 0,
        noContext: true,
        suppressNonSpeechTokens: true,
        // Keeps the weights resident for back-to-back captures; released
        // after an idle period by OfflineTranscriptionService.
        keepModelLoaded: true,
      ),
      modelPath: modelPath,
      onProgress: onProgress,
    );
    return res.text;
  }

  @override
  Future<void> release() =>
      const wg.Whisper(model: wg.WhisperModel.tiny).releaseModel();
}

enum SttPhase { loadingModel, transcribing }

/// Top-level so the isolate closure captures only the two paths.
Future<NormalizeResult> _normalizeInBackground(String input, String output) =>
    Isolate.run(() => PcmAudio.normalizeWav(input, output));

/// Offline speech-to-text: validates and converts audio, runs Whisper
/// locally and cleans the output. No network access happens here.
class OfflineTranscriptionService {
  OfflineTranscriptionService({
    required this.store,
    required this.engine,
    Future<Directory> Function()? tempDir,
    bool Function()? platformSupported,
    Future<int?> Function()? deviceRamMb,
    this.idleRelease = const Duration(seconds: 90),
  }) : _tempDir = tempDir ?? getTemporaryDirectory,
       _platformSupported = platformSupported ?? _defaultSupported,
       deviceRamMb = deviceRamMb ?? DeviceMemory.physicalMb;

  final ModelStore store;
  final WhisperEngine engine;
  final Future<Directory> Function() _tempDir;
  final bool Function() _platformSupported;
  final Duration idleRelease;

  /// Physical memory of the device in MB (null when unknown).
  final Future<int?> Function() deviceRamMb;
  Timer? _idle;
  bool _resident = false;
  Future<void>? _running;

  static bool _defaultSupported() =>
      Platform.isAndroid ||
      Platform.isIOS ||
      Platform.isMacOS ||
      Platform.isLinux;

  bool get isPlatformSupported => _platformSupported();

  /// Leaves at least one core for the UI; 4 threads is whisper.cpp's sweet
  /// spot on phones (more threads cost battery without lowering latency).
  static int threadCount([int? cores]) =>
      math.max(1, math.min(4, (cores ?? Platform.numberOfProcessors) - 1));

  Future<OfflineTranscript> transcribe({
    required String audioPath,
    required WhisperModelSpec model,
    required SpeechLanguage language,
    void Function(SttPhase phase, double? progress)? onPhase,
  }) async {
    if (!model.supportedOn(await deviceRamMb())) {
      throw const SttFailure(SttFailureKind.unsupportedDevice, 'memory');
    }
    // One inference at a time: two would double peak memory.
    while (_running != null) {
      await _running!.catchError((_) {});
    }
    final done = Completer<void>();
    _running = done.future;
    _idle?.cancel();
    try {
      return await _transcribe(audioPath, model, language, onPhase);
    } finally {
      _running = null;
      done.complete();
      _scheduleRelease();
    }
  }

  Future<OfflineTranscript> _transcribe(
    String audioPath,
    WhisperModelSpec model,
    SpeechLanguage language,
    void Function(SttPhase phase, double? progress)? onPhase,
  ) async {
    final sw = Stopwatch()..start();
    if (!isPlatformSupported) {
      throw const SttFailure(SttFailureKind.unsupportedDevice);
    }
    onPhase?.call(SttPhase.loadingModel, null);
    if (!await store.isInstalled(model)) {
      throw const SttFailure(SttFailureKind.modelMissing);
    }
    final input = File(audioPath);
    if (!await input.exists() || await input.length() < 64) {
      throw const SttFailure(SttFailureKind.emptyAudio);
    }

    // ---- Convert to 16 kHz mono PCM16 + silence gate (background isolate)
    final tmp = await (await _tempDir()).createTemp('stt_');
    try {
      var whisperInput = audioPath;
      var audioMs = 0;
      if (PcmAudio.looksLikeWav(await _head(input))) {
        final out = p.join(tmp.path, 'speech.wav');
        final NormalizeResult r;
        try {
          r = await _normalizeInBackground(audioPath, out);
        } on AudioFormatException catch (e) {
          throw SttFailure(SttFailureKind.emptyAudio, e.message);
        }
        audioMs = r.stats.durationMs;
        if (r.stats.isEmpty) {
          throw const SttFailure(SttFailureKind.emptyAudio);
        }
        if (r.outputPath == null) {
          throw const SttFailure(SttFailureKind.silence);
        }
        whisperInput = r.outputPath!;
      }
      // Non-WAV input (e.g. an AAC capture recorded in cloud mode) is
      // converted by the plugin itself before inference.

      // ---- Inference -----------------------------------------------------
      final modelFile = await store.fileFor(model);
      var started = false;
      String raw;
      try {
        raw = await engine.transcribe(
          audioPath: whisperInput,
          modelPath: modelFile.path,
          language: language.whisperCode,
          threads: threadCount(),
          onProgress: (pct) {
            started = true;
            onPhase?.call(SttPhase.transcribing, (pct / 100).clamp(0.0, 1.0));
          },
        );
        _resident = true;
      } on SttFailure {
        rethrow;
      } catch (e) {
        LogRedactor.log('whisper failed: ${e.runtimeType}');
        throw _mapEngineError(e);
      }
      if (!started) onPhase?.call(SttPhase.transcribing, 1);
      final text = cleanTranscript(raw);
      if (text.isEmpty) throw const SttFailure(SttFailureKind.silence);
      return OfflineTranscript(
        text: text,
        language: language.storedCode,
        requested: language,
        model: model,
        audioMs: audioMs,
        elapsed: sw.elapsed,
      );
    } finally {
      unawaited(tmp.delete(recursive: true).catchError((_) => tmp));
    }
  }

  static Future<Uint8List> _head(File f) async {
    final raf = await f.open();
    try {
      return await raf.read(12);
    } finally {
      await raf.close();
    }
  }

  static SttFailure _mapEngineError(Object e) {
    final s = e.toString().toLowerCase();
    if (e is ArgumentError && s.contains('dynamic library') ||
        s.contains('failed to load dynamic library') ||
        e is UnsupportedError) {
      return SttFailure(SttFailureKind.unsupportedDevice, e.toString());
    }
    if (s.contains('failed to load model') ||
        s.contains('failed to initialize whisper context')) {
      return SttFailure(SttFailureKind.modelMissing, e.toString());
    }
    if (s.contains('failed to open wav')) {
      return SttFailure(SttFailureKind.emptyAudio, e.toString());
    }
    return SttFailure(SttFailureKind.failed, e.toString());
  }

  void _scheduleRelease() {
    _idle?.cancel();
    if (!_resident) return;
    _idle = Timer(idleRelease, releaseModel);
  }

  /// Frees the resident model (≈ 270–390 MB). Called after [idleRelease]
  /// and when the app goes to the background.
  Future<void> releaseModel() async {
    _idle?.cancel();
    if (!_resident || _running != null) return;
    _resident = false;
    try {
      await engine.release();
    } catch (_) {
      // Nothing parked or library unavailable: nothing to free.
    }
  }

  // ---- Output cleanup ------------------------------------------------------

  static final _nonSpeech = RegExp(
    r'\[[^\]]{0,40}\]|\((?:music|applause|laughs?|laughter|silence|noise|'
    r'musique|rires|applaudissements|موسيقى|music playing)\)|[♪♫]+|\*[^*]{0,30}\*',
    caseSensitive: false,
  );

  /// Phrases Whisper is known to emit on silence or noise (subtitle credits
  /// from its training data). Removed wherever they appear.
  static final _hallucinations = <RegExp>[
    RegExp(
      r"sous-titr(?:age|es)[^\n]*?(?:amara\.org|radio-canada|st'? ?\d+)\.?",
      caseSensitive: false,
    ),
    RegExp(r'subtitles? by[^.\n]*\.?', caseSensitive: false),
    RegExp(r'thanks? (?:you )?for watching[.!]?', caseSensitive: false),
    RegExp(r'please subscribe[^.\n]*[.!]?', caseSensitive: false),
    RegExp(r'subtítulos (?:realizados )?por[^.\n]*\.?', caseSensitive: false),
    RegExp(r'ترجمة\s+نانسي\s+قنقر'),
    RegExp(r'اشتركوا في القناة'),
  ];

  static String cleanTranscript(String raw, {String? prompt}) {
    var t = raw.replaceAll(_nonSpeech, ' ');
    for (final h in _hallucinations) {
      t = t.replaceAll(h, ' ');
    }
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    // The decoder occasionally echoes the primer prompt on near-silence.
    if (prompt != null && t == prompt.trim()) return '';
    // Collapse a phrase repeated 3+ times in a row (decoder loop).
    t = t.replaceAllMapped(
      RegExp(r'(\b.{4,60}?[.!?،,]?)(?:\s*\1){2,}', unicode: true),
      (m) => m[1]!,
    );
    if (RegExp(r'^[\s.,!?…\-–—،؟]*$').hasMatch(t)) return '';
    return repairHomophones(t);
  }

  static const _deadlineWords =
      'today|tonight|tomorrow|noon|midnight|monday|tuesday|wednesday|'
      'thursday|friday|saturday|sunday|next|the|this|end|then|now|'
      'january|february|march|april|may|june|july|august|september|'
      'october|november|december|eod|eow|morning|evening|afternoon';

  static final _byList = RegExp(
    r'(^|[.!?;:]\s+|\b(?:and|also|then|please|to)\s+)by\s+'
    '(?!(?:$_deadlineWords)\\b|\\d)'
    r'(?=[^.!?;]*?(?:,|\band\b|&))',
    caseSensitive: false,
  );

  /// Whisper writes "buy milk, eggs and bread" as "by milk, eggs and
  /// bread" (same sound). Only a clause-initial "by" (or "to by") that
  /// introduces a list, and is not followed by a deadline word or a
  /// number, is changed: "finish it by Friday" stays untouched.
  static String repairHomophones(String t) => t.replaceAllMapped(_byList, (m) {
    final lead = m[1]!;
    final by = m[0]!.substring(lead.length, lead.length + 2);
    // A new sentence starts with a capital, as Whisper would write it.
    final capital = by == 'By' || RegExp(r'[.!?]\s+$').hasMatch(lead);
    return '$lead${capital ? 'Buy' : 'buy'} ';
  });
}
