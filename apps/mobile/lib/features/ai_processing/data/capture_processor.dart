import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constants/plan_limits.dart';
import '../../../core/errors/failures.dart';
import '../../../core/providers.dart';
import '../../../core/security/log_redactor.dart';
import '../../../core/services/settings_controller.dart';
import '../../recording/data/capture_repository.dart';
import '../domain/extraction_models.dart';
import '../domain/extraction_validator.dart';
import 'cloud_ai_client.dart';
import 'local_rule_parser.dart';

enum ProcStage { preparing, transcribing, understanding, organizing, ready }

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

class FailedUpdate extends ProcessingUpdate {
  const FailedUpdate(this.failure);
  final AppFailure failure;
}

final captureProcessorProvider = Provider<CaptureProcessor>(
  (ref) => CaptureProcessor(
    captures: ref.watch(captureRepositoryProvider),
    cloud: ref.watch(cloudAiClientProvider),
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
    required this.retainAudio,
    required this.now,
    required this.locale,
  });

  final CaptureRepository captures;
  final CloudAiClient cloud;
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
      final useCloud = cloud.isAvailable && !forceLocal;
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
