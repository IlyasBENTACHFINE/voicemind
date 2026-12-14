import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';
import '../../calendar/data/event_repository.dart';
import '../../notes/data/note_repository.dart';
import '../../recording/data/capture_repository.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../shopping/data/shopping_repository.dart';
import '../../tasks/data/task_repository.dart';
import '../domain/extraction_models.dart';

final itemCommitServiceProvider = Provider<ItemCommitService>(
  (ref) => ItemCommitService(
    db: ref.watch(databaseProvider),
    tasks: ref.watch(taskRepositoryProvider),
    notes: ref.watch(noteRepositoryProvider),
    events: ref.watch(eventRepositoryProvider),
    reminders: ref.watch(reminderRepositoryProvider),
    shopping: ref.watch(shoppingRepositoryProvider),
    captures: ref.watch(captureRepositoryProvider),
    zone: () => ref.read(timezoneNameProvider),
  ),
);

/// Persists user-approved extracted items as real records. Nothing is
/// written until the user approves in the review screen.
class ItemCommitService {
  ItemCommitService({
    required this.db,
    required this.tasks,
    required this.notes,
    required this.events,
    required this.reminders,
    required this.shopping,
    required this.captures,
    required this.zone,
  });

  final AppDatabase db;
  final TaskRepository tasks;
  final NoteRepository notes;
  final EventRepository events;
  final ReminderRepository reminders;
  final ShoppingRepository shopping;
  final CaptureRepository captures;
  final String Function() zone;

  static int priorityToInt(ItemPriority p) => switch (p) {
    ItemPriority.none => 0,
    ItemPriority.low => 1,
    ItemPriority.medium => 2,
    ItemPriority.high => 3,
  };

  Future<int> commit(String? captureId, List<ExtractedItem> items) async {
    var saved = 0;
    await db.transaction(() async {
      for (final item in items) {
        await commitOne(item, captureId: captureId);
        saved++;
      }
      if (captureId != null) await captures.markDone(captureId, saved);
    });
    return saved;
  }

  Future<void> commitOne(ExtractedItem i, {String? captureId}) async {
    final tzName = i.timezone ?? zone();
    final at = Dates.toInstant(i.date, i.time, tzName)?.toLocal();
    final desc = _description(i);
    switch (i.type) {
      case ItemType.task:
        await tasks.create(
          title: i.title,
          description: desc,
          dueAt: at,
          hasDueTime: i.time != null,
          priority: priorityToInt(i.priority),
          category: i.category,
          recurrence: i.recurrence,
          sourceCaptureId: captureId,
        );
      case ItemType.event when at == null:
        // Defensive: the review screen requires a date for events. If one
        // slips through, keep it as an undated task rather than invent a day.
        await tasks.create(
          title: i.title,
          description: desc,
          priority: priorityToInt(i.priority),
          category: i.category,
          sourceCaptureId: captureId,
        );
      case ItemType.event:
        final start = at!;
        final end = i.endTime == null
            ? null
            : Dates.toInstant(i.date, i.endTime, tzName)?.toLocal();
        await events.create(
          title: i.title,
          startAt: start,
          endAt:
              end ??
              (i.time != null ? start.add(const Duration(hours: 1)) : null),
          allDay: i.time == null,
          description: desc,
          location: i.location,
          category: i.category,
          recurrence: i.recurrence,
          sourceCaptureId: captureId,
        );
      case ItemType.reminder:
        await reminders.create(
          title: i.title,
          remindAt: at,
          hasTime: i.time != null,
          recurrence: i.recurrence,
          sourceCaptureId: captureId,
        );
      case ItemType.note:
      case ItemType.idea:
        await notes.create(
          title: i.title,
          body: desc ?? '',
          category: i.category,
          isIdea: i.type == ItemType.idea,
          tags: [if (i.type == ItemType.idea) 'idea'],
          sourceCaptureId: captureId,
        );
      case ItemType.shoppingList:
        await shopping.createList(
          i.title,
          items: i.listItems,
          sourceCaptureId: captureId,
        );
    }
  }

  String? _description(ExtractedItem i) {
    final parts = <String>[
      if (i.description != null && i.description!.isNotEmpty) i.description!,
      if (i.people.isNotEmpty) '👤 ${i.people.join(', ')}',
      if (i.location != null && i.type != ItemType.event) '📍 ${i.location}',
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }
}
