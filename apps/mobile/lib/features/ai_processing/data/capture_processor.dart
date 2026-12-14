import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constants/plan_limits.dart';
import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/providers.dart';
import '../../../core/security/log_redactor.dart';
import '../../../core/services/settings_controller.dart';
import '../../recording/data/capture_repository.dart';
import '../domain/extraction_models.dart';
import '../domain/extraction_validator.dart';
import '../../transcription/data/offline_transcription_service.dart';
import '../../transcription/data/transcription_providers.dart';
import '../../transcription/domain/transcription_models.dart';
import 'cloud_ai_client.dart';
import 'local_rule_parser.dart';

enum ProcStage {
  preparing,
  loadingModel,
  transcribing,
  understanding,
  organizing,
  ready,
}

sealed class ProcessingUpdate {
  const ProcessingUpdate();
}

class StageUpdate extends ProcessingUpdate {
  const StageUpdate(this.stage, {this.progress});
  final ProcStage stage;
  final double? progress; // null = indeterminate (waiting on server)
}

class ReadyUpdate extends ProcessingUpdate {
  const ReadyUpdate(this.source);
  final ExtractionSource source;
}

class NeedsTranscriptUpdate extends ProcessingUpdate {
  const NeedsTranscriptUpdate();
}

class QueuedUpdate extends ProcessingUpdate {
  const QueuedUpdate();
}

/// On-device transcription finished: the UI shows the editable transcript
/// and continues with [CaptureProcessor.reprocessWithTranscript].
class TranscriptReadyUpdate extends ProcessingUpdate {
  const TranscriptReadyUpdate(this.transcript);
  final OfflineTranscript transcript;
}

/// On-device transcription could not run or heard nothing. The capture is
/// kept; the UI offers the matching fix (download model, record again,
/// type the text).
class SttProblemUpdate extends ProcessingUpdate {
  const SttProblemUpdate(this.kind, this.model);
  final SttFailureKind kind;
  final WhisperModelSpec model;
}

class FailedUpdate extends ProcessingUpdate {
  const FailedUpdate(this.failure);
  final AppFailure failure;
}

final captureProcessorProvider = Provider<CaptureProcessor>(
  (ref) => CaptureProcessor(
    captures: ref.watch(captureRepositoryProvider),
    cloud: ref.watch(cloudAiClientProvider),
    offline: ref.watch(offlineTranscriptionProvider),
    sttPrefs: () => ref.read(sttPrefsProvider),
    isOnline: () => ref.read(isOnlineProvider),
    retainAudio: () => ref.read(settingsProvider).audioRetention,
    now: ref.watch(nowInZoneProvider),
    locale: () =>
        ref.read(settingsProvider).localeCode ??
        Platform.localeName.split('_').first,
  ),
);

/// Orchestrates: audio validation → transcription → extraction → schema
/// validation → stored for review. Each stage is persisted, so a crash or
/// network loss never loses the user's capture.
class CaptureProcessor {
  CaptureProcessor({
    required this.captures,
    required this.cloud,
    required this.isOnline,
    this.offline,
    SttPrefs Function()? sttPrefs,
    required this.retainAudio,
    required this.now,
    required this.locale,
  }) : sttPrefs =
           sttPrefs ??
           (() => SttPrefs(
             engine: cloud.isAvailable
                 ? TranscriptionEngine.cloud
                 : TranscriptionEngine.offline,
             model: WhisperModelSpec.tiny,
             language: SpeechLanguage.auto,
             cloudAvailable: cloud.isAvailable,
           ));

  final CaptureRepository captures;
  final CloudAiClient cloud;
  final OfflineTranscriptionService? offline;
  final SttPrefs Function() sttPrefs;
  final bool Function() isOnline;
  final bool Function() retainAudio;
  final tz.TZDateTime Function() now;
  final String Function() locale;

  Stream<ProcessingUpdate> process(
    String captureId, {
    bool forceLocal = false,
  }) async* {
    final c = await captures.byId(captureId);
    if (c == null) {
      yield const FailedUpdate(
        AppFailure(FailureKind.unknown, 'capture not found'),
      );
      return;
    }
    await captures.setStatus(captureId, CaptureStatus.processing);
    yield const StageUpdate(ProcStage.preparing);

    var transcript = c.transcript;
    try {
      // ---- 1. Transcription --------------------------------------------
      if (transcript == null || transcript.trim().isEmpty) {
        if (c.inputType != 'voice' || c.audioPath == null) {
          throw const AppFailure(
            FailureKind.invalidResponse,
            'nothing to process',
          );
        }
        final prefs = sttPrefs();
        final cloudWanted =
            prefs.engine == TranscriptionEngine.cloud && cloud.isAvailable;
        // On-device when chosen, and as an automatic fallback when cloud
        // was chosen but there is no connection and a model is installed.
        final useOnDevice =
            offline != null &&
            (!cloudWanted ||
                !isOnline() && await offline!.store.isInstalled(prefs.model));
        if (useOnDevice) {
          yield* _transcribeOnDevice(c, prefs);
          return;
        }
        if (!cloud.isAvailable) {
          await captures.setStatus(captureId, CaptureStatus.needsTranscript);
          yield const NeedsTranscriptUpdate();
          return;
        }
        if (!isOnline()) {
          await captures.setStatus(captureId, CaptureStatus.queued);
          yield const QueuedUpdate();
          return;
        }
        final file = File(c.audioPath!);
        if (!await file.exists() ||
            await file.length() == 0 ||
            c.durationMs < AppConstants.minRecordingMs) {
          throw const AppFailure(
            FailureKind.invalidResponse,
            'empty recording',
          );
        }
        final progress = StreamController<double>();
        final future = cloud.transcribe(
          idempotencyKey: '${c.idempotencyKey}:t',
          audioPath: c.audioPath!,
          durationMs: c.durationMs,
          timezone: c.timezone,
          retainAudio: retainAudio(),
          onUploadProgress: progress.add,
        );
        unawaited(
          future
              .whenComplete(progress.close)
              .catchError((_) => const TranscriptionResponse('', null)),
        );
        yield const StageUpdate(ProcStage.transcribing, progress: 0);
        await for (final p in progress.stream) {
          // Upload progress is real; after upload completes we wait on the
          // server (indeterminate).
          yield StageUpdate(
            ProcStage.transcribing,
            progress: p >= 1 ? null : p,
          );
        }
        final res = await future;
        transcript = res.transcript.trim();
        await captures.setTranscript(
          captureId,
          transcript,
          language: res.language,
        );
        if (!retainAudio()) await captures.deleteAudio(captureId);
        if (transcript.isEmpty) {
          throw const AppFailure(
            FailureKind.invalidResponse,
            'no speech detected',
          );
        }
      }

      // ---- 2. Extraction -------------------------------------------------
      ExtractionResult result;
      ExtractionSource source;
      // On-device transcription users never wait for the network: without
      // a connection the transcript is organized by the offline parser.
      final onDeviceUser = sttPrefs().engine == TranscriptionEngine.offline;
      final useCloud =
          cloud.isAvailable && !forceLocal && !(onDeviceUser && !isOnline());
      if (useCloud && !isOnline()) {
        await captures.setStatus(captureId, CaptureStatus.queued);
        yield const QueuedUpdate();
        return;
      }
      yield const StageUpdate(ProcStage.understanding);
      if (useCloud) {
        result = await cloud.extract(
          idempotencyKey: '${c.idempotencyKey}:e:${transcript.hashCode}',
          text: transcript,
          timezone: c.timezone,
          recordedAt: c.recordedAt,
          locale: locale(),
        );
        source = ExtractionSource.cloudAi;
      } else {
        final ref = tz.TZDateTime.from(
          c.recordedAt,
          tz.getLocation(c.timezone),
        );
        result = LocalRuleParser(timezone: c.timezone)
            .parse(transcript, now: ref);
        source = ExtractionSource.localParser;
      }

      yield const StageUpdate(ProcStage.organizing);
      result = ExtractionValidator.sanitize(result, timezone: c.timezone);
      await captures.setExtraction(
        captureId,
        json: jsonEncode(result.toJson()),
        usedLocalParser: source == ExtractionSource.localParser,
        language: result.language,
      );
      // Raw audio is removed once processing succeeded (on-device
      // captures keep it until this point), unless retention is enabled.
      if (!retainAudio()) await captures.deleteAudio(captureId);
      yield const StageUpdate(ProcStage.ready);
      yield ReadyUpdate(source);
    } on AppFailure catch (f) {
      LogRedactor.log('processing failed: ${f.kind}');
      if (f.isRetryable) {
        await captures.incrementAttempts(captureId);
        await captures.setStatus(
          captureId,
          CaptureStatus.queued,
          error: f.kind.name,
        );
        yield f.kind == FailureKind.offline
            ? const QueuedUpdate()
            : FailedUpdate(f);
      } else {
        await captures.setStatus(
          captureId,
          CaptureStatus.failed,
          error: f.kind.name,
        );
        yield FailedUpdate(f);
      }
    } catch (e) {
      LogRedactor.log('processing error: $e');
      await captures.setStatus(
        captureId,
        CaptureStatus.failed,
        error: 'unknown',
      );
      yield FailedUpdate(AppFailure(FailureKind.unknown, e.toString()));
    }
  }

  /// Runs on-device transcription again with an explicit [language], e.g.
  /// when automatic detection took Arabic speech for English. Only possible
  /// while the recording still exists (it is kept until the transcript is
  /// organized, or longer if the user enabled audio retention).
  Stream<ProcessingUpdate> retranscribe(
    String captureId,
    SpeechLanguage language,
  ) async* {
    final c = await captures.byId(captureId);
    final prefs = sttPrefs();
    if (c == null || c.audioPath == null || offline == null) {
      yield SttProblemUpdate(SttFailureKind.emptyAudio, prefs.model);
      return;
    }
    await captures.setStatus(captureId, CaptureStatus.processing);
    yield const StageUpdate(ProcStage.preparing);
    yield* _transcribeOnDevice(c, prefs, language: language);
  }

  Stream<ProcessingUpdate> _transcribeOnDevice(
    CaptureRow c,
    SttPrefs prefs, {
    SpeechLanguage? language,
  }) async* {
    final stt = offline!;
    final events = StreamController<StageUpdate>();
    final future = stt.transcribe(
      audioPath: c.audioPath!,
      model: prefs.model,
      language: language ?? prefs.language,
      onPhase: (phase, progress) {
        if (events.isClosed) return;
        events.add(
          StageUpdate(
            phase == SttPhase.loadingModel
                ? ProcStage.loadingModel
                : ProcStage.transcribing,
            progress: progress,
          ),
        );
      },
    );
    unawaited(
      future
          .then<void>((_) {}, onError: (Object _) {})
          .whenComplete(events.close),
    );
    yield* events.stream;
    try {
      final t = await future;
      await captures.setTranscript(c.id, t.text, language: t.language);
      await captures.setStatus(c.id, CaptureStatus.transcribed);
      // The recording is kept until the user confirms the transcript (so
      // it can be transcribed again in another language) and deleted
      // right after it is organized, unless audio retention is on.
      LogRedactor.log(
        'on-device stt: ${t.model.id} ${t.elapsed.inMilliseconds} ms '
        'for ${t.audioMs} ms audio',
      );
      yield TranscriptReadyUpdate(t);
    } on SttFailure catch (f) {
      LogRedactor.log('on-device stt failed: ${f.kind.name}');
      await captures.setStatus(
        c.id,
        f.kind == SttFailureKind.failed
            ? CaptureStatus.failed
            : CaptureStatus.needsTranscript,
        error: 'stt_${f.kind.name}',
      );
      yield SttProblemUpdate(f.kind, prefs.model);
    }
  }

  /// Drains the offline queue. Called when connectivity returns and on app
  /// resume. Sequential to respect server rate limits.
  Future<int> processPending() async {
    if (!cloud.isAvailable || !isOnline()) return 0;
    var n = 0;
    for (final c in await captures.pending()) {
      final last = await process(c.id).last;
      if (last is ReadyUpdate) n++;
      if (last is QueuedUpdate) break; // still offline
    }
    return n;
  }

  /// Saves a user-corrected transcript and re-runs extraction.
  Stream<ProcessingUpdate> reprocessWithTranscript(
    String captureId,
    String transcript, {
    bool forceLocal = false,
  }) async* {
    await captures.setTranscript(captureId, transcript.trim());
    yield* process(captureId, forceLocal: forceLocal);
  }
}
