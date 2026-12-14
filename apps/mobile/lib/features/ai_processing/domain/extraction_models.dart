// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'extraction_models.freezed.dart';
part 'extraction_models.g.dart';

/// Item types. Mirrors `supabase/functions/_shared/schema.ts`.
enum ItemType {
  task,
  event,
  reminder,
  note,
  idea,
  @JsonValue('shopping_list')
  shoppingList,
}

enum ItemPriority { none, low, medium, high }

const kCategories = <String>[
  'work',
  'personal',
  'health',
  'finance',
  'home',
  'learning',
  'shopping',
  'other',
];

const kRecurrences = <String>['daily', 'weekly', 'monthly', 'yearly'];

/// One structured item extracted from a capture. Dates are local calendar
/// values (`yyyy-MM-dd`, `HH:mm`) interpreted in [timezone]; `null` means the
/// speaker did not say it — we never invent missing information.
@freezed
abstract class ExtractedItem with _$ExtractedItem {
  @JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: true)
  const factory ExtractedItem({
    required ItemType type,
    required String title,
    String? description,
    String? date,
    String? time,
    @JsonKey(name: 'end_time') String? endTime,
    String? timezone,
    @Default(ItemPriority.none) ItemPriority priority,
    String? category,
    String? recurrence,
    String? location,
    @Default(<String>[]) List<String> people,
    @Default(<String>[]) List<String> listItems,
    @Default(false) bool requiresClarification,
    String? clarificationQuestion,
    String? sourceText,
  }) = _ExtractedItem;

  factory ExtractedItem.fromJson(Map<String, dynamic> json) =>
      _$ExtractedItemFromJson(json);
}

@freezed
abstract class ExtractionResult with _$ExtractionResult {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory ExtractionResult({
    String? language,
    String? summary,
    @Default(<ExtractedItem>[]) List<ExtractedItem> items,
  }) = _ExtractionResult;

  factory ExtractionResult.fromJson(Map<String, dynamic> json) =>
      _$ExtractionResultFromJson(json);
}

/// Where an extraction came from. Shown to the user so on-device rule-based
/// parsing is never presented as AI.
enum ExtractionSource { cloudAi, localParser }

class ProcessedCapture {
  const ProcessedCapture({
    required this.transcript,
    required this.result,
    required this.source,
  });

  final String transcript;
  final ExtractionResult result;
  final ExtractionSource source;
}
