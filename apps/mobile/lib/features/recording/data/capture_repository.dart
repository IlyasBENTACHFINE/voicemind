import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';

abstract final class CaptureStatus {
  static const recorded = 'recorded';
  static const queued = 'queued';
  static const needsTranscript = 'needs_transcript';
  static const processing = 'processing';

  /// Transcribed on-device; waiting for the user to check the transcript.
  static const transcribed = 'transcribed';
  static const review = 'review';
  static const done = 'done';
  static const failed = 'failed';
}

final captureRepositoryProvider = Provider<CaptureRepository>(
  (ref) =>
      CaptureRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

class CaptureRepository {
  CaptureRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  Future<String> create({
    required String inputType,
    required String timezone,
    String? audioPath,
    int durationMs = 0,
    String? transcript,
  }) async {
    final id = newId();
    final now = _clock();
    await _db
        .into(_db.captures)
        .insert(
          CapturesCompanion.insert(
            id: Value(id),
            inputType: inputType,
            status: CaptureStatus.recorded,
            audioPath: Value(audioPath),
            durationMs: Value(durationMs),
            transcript: Value(transcript),
            idempotencyKey: newId(),
            timezone: timezone,
            recordedAt: now,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<CaptureRow?> byId(String id) => (_db.select(
    _db.captures,
  )..where((c) => c.id.equals(id))).getSingleOrNull();

  Stream<CaptureRow?> watchById(String id) => (_db.select(
    _db.captures,
  )..where((c) => c.id.equals(id))).watchSingleOrNull();

  Stream<List<CaptureRow>> watchAll({int? limit}) {
    final sel = _db.select(_db.captures)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.desc(c.recordedAt)]);
    if (limit != null) sel.limit(limit);
    return sel.watch();
  }

  Future<List<CaptureRow>> pending() =>
      (_db.select(_db.captures)
            ..where(
              (c) =>
                  c.deletedAt.isNull() &
                  c.status.isIn([CaptureStatus.queued]) &
                  c.attempts.isSmallerThanValue(6),
            )
            ..orderBy([(c) => OrderingTerm.asc(c.recordedAt)]))
          .get();

  Future<void> setStatus(String id, String status, {String? error}) =>
      (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
        CapturesCompanion(
          status: Value(status),
          errorMessage: Value(error),
          updatedAt: Value(_clock()),
        ),
      );

  Future<void> incrementAttempts(String id) => _db.customUpdate(
    'UPDATE captures SET attempts = attempts + 1 WHERE id = ?',
    variables: [Variable.withString(id)],
    updates: {_db.captures},
  );

  Future<void> setTranscript(
    String id,
    String transcript, {
    String? language,
  }) => (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
    CapturesCompanion(
      transcript: Value(transcript),
      language: Value(language),
      updatedAt: Value(_clock()),
    ),
  );

  Future<void> setExtraction(
    String id, {
    required String json,
    required bool usedLocalParser,
    String? language,
  }) => (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
    CapturesCompanion(
      extractionJson: Value(json),
      usedLocalParser: Value(usedLocalParser),
      language: language == null ? const Value.absent() : Value(language),
      status: const Value(CaptureStatus.review),
      errorMessage: const Value(null),
      updatedAt: Value(_clock()),
    ),
  );

  Future<void> markDone(String id, int savedCount) =>
      (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
        CapturesCompanion(
          status: const Value(CaptureStatus.done),
          savedItemCount: Value(savedCount),
          updatedAt: Value(_clock()),
        ),
      );

  /// Deletes the local audio file but keeps transcript and metadata.
  Future<void> deleteAudio(String id) async {
    final c = await byId(id);
    if (c?.audioPath != null) {
      final f = File(c!.audioPath!);
      if (await f.exists()) await f.delete();
    }
    await (_db.update(_db.captures)..where((x) => x.id.equals(id))).write(
      CapturesCompanion(
        audioPath: const Value(null),
        updatedAt: Value(_clock()),
      ),
    );
  }

  /// New idempotency key: used when the user explicitly asks to reprocess.
  Future<void> rotateIdempotencyKey(String id) =>
      (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
        CapturesCompanion(
          idempotencyKey: Value(newId()),
          attempts: const Value(0),
        ),
      );

  Future<void> delete(String id) async {
    await deleteAudio(id);
    await (_db.update(_db.captures)..where((c) => c.id.equals(id))).write(
      CapturesCompanion(
        deletedAt: Value(_clock()),
        transcript: const Value(null),
        extractionJson: const Value(null),
        updatedAt: Value(_clock()),
      ),
    );
  }
}
