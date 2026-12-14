import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:voicemind/core/database/app_database.dart';
import 'package:voicemind/core/errors/failures.dart';
import 'package:voicemind/core/services/notification_service.dart';
import 'package:voicemind/features/ai_processing/data/capture_processor.dart';
import 'package:voicemind/features/ai_processing/data/cloud_ai_client.dart';
import 'package:voicemind/features/ai_processing/data/item_commit_service.dart';
import 'package:voicemind/features/ai_processing/domain/extraction_models.dart';
import 'package:voicemind/features/calendar/data/event_repository.dart';
import 'package:voicemind/features/notes/data/note_repository.dart';
import 'package:voicemind/features/recording/data/capture_repository.dart';
import 'package:voicemind/features/reminders/data/reminder_repository.dart';
import 'package:voicemind/features/shopping/data/shopping_repository.dart';
import 'package:voicemind/features/tasks/data/task_repository.dart';

import 'package:voicemind/features/transcription/data/offline_transcription_service.dart';
import 'package:voicemind/features/transcription/data/transcription_providers.dart';
import 'package:voicemind/features/transcription/domain/transcription_models.dart';

import '../helpers/stt_fakes.dart';
import '../helpers/test_env.dart';

class FakeCloud implements CloudAiClient {
  FakeCloud({this.available = true});
  bool available;
  Object? transcribeError;
  Object? extractError;
  String transcript = 'Tomorrow meeting with Sarah at 10';
  ExtractionResult extraction = const ExtractionResult(
    items: [
      ExtractedItem(
        type: ItemType.event,
        title: 'Meeting with Sarah',
        date: '2026-12-15',
        time: '10:00',
      ),
    ],
  );
  final keys = <String>[];

  @override
  bool get isAvailable => available;

  @override
  Future<TranscriptionResponse> transcribe({
    required String idempotencyKey,
    required String audioPath,
    required int durationMs,
    required String timezone,
    required bool retainAudio,
    String? languageHint,
    void Function(double progress)? onUploadProgress,
  }) async {
    keys.add(idempotencyKey);
    onUploadProgress?.call(0.5);
    onUploadProgress?.call(1);
    if (transcribeError != null) throw transcribeError!;
    return TranscriptionResponse(transcript, 'en');
  }

  @override
  Future<ExtractionResult> extract({
    required String idempotencyKey,
    required String text,
    required String timezone,
    required DateTime recordedAt,
    required String locale,
  }) async {
    keys.add(idempotencyKey);
    if (extractError != null) throw extractError!;
    return extraction;
  }
}

void main() {
  late AppDatabase db;
  late TestClock clock;
  late CaptureRepository captures;
  late FakeCloud cloud;
  late bool online;
  late bool retain;
  late Directory tmp;

  CaptureProcessor processor() => CaptureProcessor(
    captures: captures,
    cloud: cloud,
    isOnline: () => online,
    retainAudio: () => retain,
    now: refNow,
    locale: () => 'en',
  );

  Future<String> voiceCapture() async {
    final f = File('${tmp.path}/a.m4a')..writeAsBytesSync(List.filled(2048, 1));
    return captures.create(
      inputType: 'voice',
      timezone: kZone,
      audioPath: f.path,
      durationMs: 4000,
    );
  }

  setUp(() {
    initTz();
    db = memoryDb();
    clock = TestClock(refNow().toLocal());
    captures = CaptureRepository(db, clock.call);
    cloud = FakeCloud();
    online = true;
    retain = false;
    tmp = Directory.systemTemp.createTempSync('vm');
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  group('CaptureProcessor', () {
    test('voice → cloud transcription → extraction → review; audio deleted by default', () async {
      final id = await voiceCapture();
      final updates = await processor().process(id).toList();
      expect(updates.last, isA<ReadyUpdate>());
      expect((updates.last as ReadyUpdate).source, ExtractionSource.cloudAi);
      expect(
        updates.whereType<StageUpdate>().map((s) => s.stage),
        containsAll([
          ProcStage.transcribing,
          ProcStage.understanding,
          ProcStage.organizing,
        ]),
      );
      final c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.review);
      expect(c.transcript, cloud.transcript);
      expect(c.audioPath, isNull, reason: 'raw audio deleted after processing');
      expect(File('${tmp.path}/a.m4a').existsSync(), isFalse);
      expect(cloud.keys.first, '${c.idempotencyKey}:t');
    });

    test('audio retention keeps the file when the user opted in', () async {
      retain = true;
      final id = await voiceCapture();
      await processor().process(id).last;
      expect((await captures.byId(id))!.audioPath, isNotNull);
    });

    test('offline → queued, then processed when back online', () async {
      online = false;
      final id = await voiceCapture();
      expect(await processor().process(id).last, isA<QueuedUpdate>());
      expect((await captures.byId(id))!.status, CaptureStatus.queued);
      online = true;
      expect(await processor().processPending(), 1);
      expect((await captures.byId(id))!.status, CaptureStatus.review);
    });

    test('no backend: voice needs a typed transcript, then local parser (labelled)', () async {
      cloud.available = false;
      final id = await voiceCapture();
      expect(await processor().process(id).last, isA<NeedsTranscriptUpdate>());
      final last = await processor()
          .reprocessWithTranscript(id, 'Buy milk and eggs')
          .last;
      expect((last as ReadyUpdate).source, ExtractionSource.localParser);
      expect((await captures.byId(id))!.usedLocalParser, isTrue);
    });

    test('quota exceeded is a non-retryable failure', () async {
      cloud.extractError = const AppFailure(FailureKind.quotaExceeded);
      final id = await captures.create(
        inputType: 'text',
        timezone: kZone,
        transcript: 'call mom',
      );
      final last = await processor().process(id).last;
      expect((last as FailedUpdate).failure.kind, FailureKind.quotaExceeded);
      expect((await captures.byId(id))!.status, CaptureStatus.failed);
    });

    test('server error is retryable and increments attempts', () async {
      cloud.extractError = const AppFailure(FailureKind.server);
      final id = await captures.create(
        inputType: 'text',
        timezone: kZone,
        transcript: 'call mom',
      );
      await processor().process(id).last;
      final c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.queued);
      expect(c.attempts, 1);
    });

    test('invalid AI output is sanitized before review', () async {
      cloud.extraction = const ExtractionResult(
        items: [
          ExtractedItem(
            type: ItemType.task,
            title: 'ok',
            date: '2026-02-30',
            category: 'evil',
          ),
        ],
      );
      final id = await captures.create(
        inputType: 'text',
        timezone: kZone,
        transcript: 'x',
      );
      await processor().process(id).last;
      final json = (await captures.byId(id))!.extractionJson!;
      expect(json, isNot(contains('2026-02-30')));
      expect(json, isNot(contains('evil')));
    });

    test('empty recording is rejected without calling the server', () async {
      final id = await captures.create(
        inputType: 'voice',
        timezone: kZone,
        audioPath: '${tmp.path}/missing.m4a',
        durationMs: 4000,
      );
      expect(await processor().process(id).last, isA<FailedUpdate>());
      expect(cloud.keys, isEmpty);
    });
  });

  group('ItemCommitService', () {
    late ItemCommitService commit;
    late FakeNotificationService notifications;
    late TaskRepository tasks;

    setUp(() {
      notifications = FakeNotificationService();
      tasks = TaskRepository(db, clock.call);
      commit = ItemCommitService(
        db: db,
        tasks: tasks,
        notes: NoteRepository(db, clock.call),
        events: EventRepository(db, clock.call),
        reminders: ReminderRepository(
          db,
          notifications,
          clock.call,
          () => kZone,
        ),
        shopping: ShoppingRepository(db, clock.call),
        captures: captures,
        zone: () => kZone,
      );
    });

    test('persists every type and marks the capture done', () async {
      final id = await captures.create(
        inputType: 'text',
        timezone: kZone,
        transcript: 't',
      );
      final n = await commit.commit(id, const [
        ExtractedItem(
          type: ItemType.task,
          title: 'Pay bill',
          date: '2026-12-18',
          priority: ItemPriority.high,
        ),
        ExtractedItem(
          type: ItemType.event,
          title: 'Meeting',
          date: '2026-12-15',
          time: '10:00',
        ),
        ExtractedItem(
          type: ItemType.reminder,
          title: 'Dentist',
          date: '2026-12-18',
          time: '09:00',
        ),
        ExtractedItem(type: ItemType.idea, title: 'App idea'),
        ExtractedItem(
          type: ItemType.shoppingList,
          title: 'Groceries',
          listItems: ['Milk', 'Eggs'],
        ),
      ]);
      expect(n, 5);
      expect(await db.select(db.tasks).get(), hasLength(1));
      final ev = (await db.select(db.events).get()).single;
      // Wall-clock 10:00 in the item's zone, converted with the bundled tz db.
      final loc = tz.getLocation(kZone);
      expect(
        ev.startAt.isAtSameMomentAs(tz.TZDateTime(loc, 2026, 12, 15, 10)),
        isTrue,
      );
      expect(ev.endAt!.difference(ev.startAt), const Duration(hours: 1));
      expect((await db.select(db.notes).get()).single.isIdea, isTrue);
      expect(await db.select(db.shoppingItems).get(), hasLength(2));
      expect(notifications.scheduled, hasLength(1));
      final at = notifications.scheduled.values.single.$2;
      expect(at.isAtSameMomentAs(tz.TZDateTime(loc, 2026, 12, 18, 9)), isTrue);
      expect((await captures.byId(id))!.status, CaptureStatus.done);
    });

    test('undated event is never given an invented date', () async {
      await commit.commit(null, const [
        ExtractedItem(type: ItemType.event, title: 'Sync'),
      ]);
      expect(await db.select(db.events).get(), isEmpty);
      expect((await db.select(db.tasks).get()).single.dueAt, isNull);
    });
  });

  group('TaskRepository', () {
    test(
      'completing a recurring task creates the next occurrence with subtasks',
      () async {
        final repo = TaskRepository(db, clock.call);
        final id = await repo.create(
          title: 'Weekly review',
          dueAt: DateTime(2026, 12, 18),
          recurrence: 'weekly',
        );
        await repo.addSubtask(id, 'Inbox zero');
        final next = await repo.complete(id);
        expect(next, isNotNull);
        final n = (await repo.byId(next!))!;
        expect(n.dueAt, DateTime(2026, 12, 25));
        expect(n.completed, isFalse);
        expect(await repo.watchSubtasks(next).first, hasLength(1));
      },
    );

    test(
      'soft delete hides, restore brings back, and both mark dirty for sync',
      () async {
        final repo = TaskRepository(db, clock.call);
        final id = await repo.create(title: 'X');
        await repo.softDelete(id);
        final row = (await db.select(db.tasks).get()).single;
        expect(row.deletedAt, isNotNull);
        expect(row.dirty, isTrue);
        await repo.restore(id);
        expect((await repo.byId(id))!.deletedAt, isNull);
      },
    );
  });

  group('ReminderRepository', () {
    test(
      'past one-off reminders are not scheduled; snooze reschedules',
      () async {
        final n = FakeNotificationService();
        final repo = ReminderRepository(db, n, clock.call, () => kZone);
        await repo.create(title: 'Past', remindAt: DateTime(2020));
        expect(n.scheduled, isEmpty);
        final id = await repo.create(
          title: 'Soon',
          remindAt: clock.now.add(const Duration(hours: 1)),
        );
        expect(n.scheduled, hasLength(1));
        final r = await (db.select(
          db.reminders,
        )..where((t) => t.id.equals(id))).getSingle();
        await repo.snooze(r, const Duration(minutes: 10));
        expect(n.scheduled, hasLength(1));
      },
    );
  });

  group('on-device transcription (whisper engine faked here; real engine '
      'in test/native)', () {
    late FakeWhisperEngine engine;

    Future<CaptureProcessor> onDevice({
      TranscriptionEngine pref = TranscriptionEngine.offline,
      Set<WhisperModelSpec> installed = const {WhisperModelSpec.tiny},
      SpeechLanguage language = SpeechLanguage.auto,
    }) async {
      final models = Directory('${tmp.path}/m')..createSync();
      final stt = OfflineTranscriptionService(
        store: await fakeStore(models, installed: installed),
        engine: engine,
        tempDir: () async => tmp,
        platformSupported: () => true,
      );
      return CaptureProcessor(
        captures: captures,
        cloud: cloud,
        offline: stt,
        sttPrefs: () => SttPrefs(
          engine: pref,
          model: WhisperModelSpec.tiny,
          language: language,
          cloudAvailable: cloud.isAvailable,
        ),
        isOnline: () => online,
        retainAudio: () => retain,
        now: refNow,
        locale: () => 'en',
      );
    }

    Future<String> wavCapture() async {
      final f = speechLikeWav('${tmp.path}/c.wav');
      return captures.create(
        inputType: 'voice',
        timezone: kZone,
        audioPath: f.path,
        durationMs: 4000,
      );
    }

    setUp(() => engine = FakeWhisperEngine());

    test('airplane mode, no backend: record → local Whisper → editable '
        'transcript → offline parser → review; no cloud call', () async {
      cloud.available = false;
      online = false;
      final p = await onDevice();
      final id = await wavCapture();

      final first = await p.process(id).toList();
      final stages = first.whereType<StageUpdate>().map((u) => u.stage);
      expect(
        stages,
        containsAllInOrder([
          ProcStage.preparing,
          ProcStage.loadingModel,
          ProcStage.transcribing,
        ]),
      );
      final ready = first.last as TranscriptReadyUpdate;
      expect(ready.transcript.text, contains('call Sarah'));
      var c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.transcribed);
      expect(c.transcript, contains('call Sarah'));
      expect(
        c.audioPath,
        isNotNull,
        reason: 'kept until the transcript is confirmed (re-transcription)',
      );

      // The user edits the transcript, then organizes.
      final second = await p
          .reprocessWithTranscript(
            id,
            '${ready.transcript.text} Also buy bread.',
          )
          .toList();
      expect(second.last, isA<ReadyUpdate>());
      expect((second.last as ReadyUpdate).source, ExtractionSource.localParser);
      c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.review);
      expect(c.extractionJson, contains('shopping_list'));
      expect(c.audioPath, isNull, reason: 'audio deleted once organized');
      expect(cloud.keys, isEmpty, reason: 'no external API call');
      expect(engine.calls.single['language'], 'auto');
      expect(engine.calls.single['translate'], isFalse);
    });

    test('wrong auto-detected language: re-transcribe in Arabic with the '
        'same recording, forced "ar", no translation', () async {
      cloud.available = false;
      online = false;
      final p = await onDevice();
      final id = await wavCapture();
      engine.text = 'Tomorrow I have a meeting with the dean.';
      final first = await p.process(id).toList();
      expect((first.last as TranscriptReadyUpdate).transcript.language, isNull);
      engine.text = 'غدا عندي اجتماع مع العميد';
      final again = await p.retranscribe(id, SpeechLanguage.ar).toList();
      final t = (again.last as TranscriptReadyUpdate).transcript;
      expect(t.text, 'غدا عندي اجتماع مع العميد');
      expect(t.language, 'ar');
      expect(engine.calls.map((c) => c['language']), ['auto', 'ar']);
      expect(engine.calls.every((c) => c['translate'] == false), isTrue);
      final c = (await captures.byId(id))!;
      expect(c.transcript, 'غدا عندي اجتماع مع العميد');
      expect(c.language, 'ar');
    });

    test('re-transcription after the audio was deleted reports it', () async {
      cloud.available = false;
      final p = await onDevice();
      final id = await wavCapture();
      await p.process(id).drain<void>();
      await p.reprocessWithTranscript(id, 'Buy milk').drain<void>();
      final out = await p.retranscribe(id, SpeechLanguage.ar).toList();
      expect((out.last as SttProblemUpdate).kind, SttFailureKind.emptyAudio);
    });

    test('backend configured but user picked on-device and is offline: '
        'parser runs locally instead of queueing', () async {
      online = false;
      final p = await onDevice();
      final id = await wavCapture();
      await p.process(id).drain<void>();
      final out = await p
          .reprocessWithTranscript(id, 'Buy milk and eggs')
          .toList();
      expect((out.last as ReadyUpdate).source, ExtractionSource.localParser);
      expect(cloud.keys, isEmpty);
    });

    test('cloud preferred, no connection, model installed → on-device '
        'fallback instead of queueing', () async {
      online = false;
      final p = await onDevice(pref: TranscriptionEngine.cloud);
      final id = await wavCapture();
      final out = await p.process(id).toList();
      expect(out.last, isA<TranscriptReadyUpdate>());
      expect(cloud.keys, isEmpty);
    });

    test(
      'cloud preferred and online → existing cloud path untouched',
      () async {
        final p = await onDevice(pref: TranscriptionEngine.cloud);
        final id = await voiceCapture();
        final out = await p.process(id).toList();
        expect(out.last, isA<ReadyUpdate>());
        expect(engine.calls, isEmpty);
        expect(cloud.keys, hasLength(2));
      },
    );

    test('model not installed → SttProblemUpdate(modelMissing); audio kept '
        'for a retry after download', () async {
      cloud.available = false;
      final p = await onDevice(installed: {});
      final id = await wavCapture();
      final out = await p.process(id).toList();
      final last = out.last as SttProblemUpdate;
      expect(last.kind, SttFailureKind.modelMissing);
      expect(last.model, WhisperModelSpec.tiny);
      final c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.needsTranscript);
      expect(c.audioPath, isNotNull);
      expect(File(c.audioPath!).existsSync(), isTrue);
    });

    test(
      'silent recording → silence problem, manual typing still works',
      () async {
        cloud.available = false;
        final p = await onDevice();
        final f = File('${tmp.path}/q.wav')
          ..writeAsBytesSync(wavBytes(Uint8List(16000 * 4), rate: 16000));
        final id = await captures.create(
          inputType: 'voice',
          timezone: kZone,
          audioPath: f.path,
          durationMs: 2000,
        );
        final out = await p.process(id).toList();
        expect((out.last as SttProblemUpdate).kind, SttFailureKind.silence);
        expect(engine.calls, isEmpty);
        final typed = await p
            .reprocessWithTranscript(id, 'Tomorrow at 9 call the bank')
            .toList();
        expect(typed.last, isA<ReadyUpdate>());
      },
    );

    test('engine failure → failed status, recording kept', () async {
      cloud.available = false;
      engine.error = Exception('failed to process audio');
      final p = await onDevice();
      final id = await wavCapture();
      final out = await p.process(id).toList();
      expect((out.last as SttProblemUpdate).kind, SttFailureKind.failed);
      final c = (await captures.byId(id))!;
      expect(c.status, CaptureStatus.failed);
      expect(c.audioPath, isNotNull);
    });

    test('audio retention on keeps the WAV after organizing', () async {
      cloud.available = false;
      retain = true;
      final p = await onDevice();
      final id = await wavCapture();
      await p.process(id).drain<void>();
      await p.reprocessWithTranscript(id, 'Buy milk').drain<void>();
      expect((await captures.byId(id))!.audioPath, isNotNull);
    });
  });
}
