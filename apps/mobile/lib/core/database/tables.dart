import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

/// Columns shared by every synchronizable, user-owned record.
///
/// * `id` is a client-generated UUID v4 so rows can be created offline and
///   keep the same primary key on the server (no remapping on sync).
/// * `deletedAt` implements soft deletion so deletions can be synchronized.
/// * `dirty` marks rows changed locally since the last successful push.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(newId)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TaskRow')
class Tasks extends Table with SyncColumns {
  TextColumn get title => text().withLength(min: 1, max: 500)();
  TextColumn get description => text().nullable()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  BoolColumn get hasDueTime => boolean().withDefault(const Constant(false))();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  TextColumn get category => text().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get recurrence => text().nullable()();
  TextColumn get sourceCaptureId => text().nullable()();
}

@DataClassName('SubtaskRow')
class Subtasks extends Table with SyncColumns {
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 500)();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

@DataClassName('NoteRow')
class Notes extends Table with SyncColumns {
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get category => text().nullable()();

  /// Comma-separated, normalized lowercase tags.
  TextColumn get tags => text().withDefault(const Constant(''))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  BoolColumn get isIdea => boolean().withDefault(const Constant(false))();
  TextColumn get sourceCaptureId => text().nullable()();
}

@DataClassName('EventRow')
class Events extends Table with SyncColumns {
  TextColumn get title => text().withLength(min: 1, max: 500)();
  TextColumn get description => text().nullable()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()();
  BoolColumn get allDay => boolean().withDefault(const Constant(false))();
  TextColumn get location => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get recurrence => text().nullable()();
  TextColumn get sourceCaptureId => text().nullable()();
}

@DataClassName('ReminderRow')
class Reminders extends Table with SyncColumns {
  TextColumn get title => text().withLength(min: 1, max: 500)();
  DateTimeColumn get remindAt => dateTime().nullable()();
  BoolColumn get hasTime => boolean().withDefault(const Constant(true))();
  TextColumn get recurrence => text().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  /// Stable 31-bit id used by the OS notification scheduler.
  IntColumn get notificationId => integer()();
  TextColumn get sourceCaptureId => text().nullable()();
}

@DataClassName('ShoppingListRow')
class ShoppingLists extends Table with SyncColumns {
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get sourceCaptureId => text().nullable()();
}

@DataClassName('ShoppingItemRow')
class ShoppingItems extends Table with SyncColumns {
  TextColumn get listId =>
      text().references(ShoppingLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get quantity => text().nullable()();
  BoolColumn get checked => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// A voice or typed capture and its processing lifecycle.
/// Status: recorded → (queued | needs_transcript | processing) → review → done
///         or failed (retryable). Never deleted implicitly.
@DataClassName('CaptureRow')
class Captures extends Table with SyncColumns {
  TextColumn get inputType => text()(); // voice | text
  TextColumn get status => text()();
  TextColumn get audioPath => text().nullable()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  TextColumn get transcript => text().nullable()();
  TextColumn get language => text().nullable()();
  TextColumn get extractionJson => text().nullable()();
  BoolColumn get usedLocalParser =>
      boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
  TextColumn get idempotencyKey => text()();
  TextColumn get timezone => text()();
  DateTimeColumn get recordedAt => dateTime()();
  IntColumn get savedItemCount => integer().withDefault(const Constant(0))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
}
