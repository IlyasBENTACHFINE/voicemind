// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extraction_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ExtractedItem _$ExtractedItemFromJson(Map<String, dynamic> json) =>
    _ExtractedItem(
      type: $enumDecode(_$ItemTypeEnumMap, json['type']),
      title: json['title'] as String,
      description: json['description'] as String?,
      date: json['date'] as String?,
      time: json['time'] as String?,
      endTime: json['end_time'] as String?,
      timezone: json['timezone'] as String?,
      priority:
          $enumDecodeNullable(_$ItemPriorityEnumMap, json['priority']) ??
          ItemPriority.none,
      category: json['category'] as String?,
      recurrence: json['recurrence'] as String?,
      location: json['location'] as String?,
      people:
          (json['people'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      listItems:
          (json['list_items'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const <String>[],
      requiresClarification: json['requires_clarification'] as bool? ?? false,
      clarificationQuestion: json['clarification_question'] as String?,
      sourceText: json['source_text'] as String?,
    );

Map<String, dynamic> _$ExtractedItemToJson(_ExtractedItem instance) =>
    <String, dynamic>{
      'type': _$ItemTypeEnumMap[instance.type]!,
      'title': instance.title,
      'description': instance.description,
      'date': instance.date,
      'time': instance.time,
      'end_time': instance.endTime,
      'timezone': instance.timezone,
      'priority': _$ItemPriorityEnumMap[instance.priority]!,
      'category': instance.category,
      'recurrence': instance.recurrence,
      'location': instance.location,
      'people': instance.people,
      'list_items': instance.listItems,
      'requires_clarification': instance.requiresClarification,
      'clarification_question': instance.clarificationQuestion,
      'source_text': instance.sourceText,
    };

const _$ItemTypeEnumMap = {
  ItemType.task: 'task',
  ItemType.event: 'event',
  ItemType.reminder: 'reminder',
  ItemType.note: 'note',
  ItemType.idea: 'idea',
  ItemType.shoppingList: 'shopping_list',
};

const _$ItemPriorityEnumMap = {
  ItemPriority.none: 'none',
  ItemPriority.low: 'low',
  ItemPriority.medium: 'medium',
  ItemPriority.high: 'high',
};

_ExtractionResult _$ExtractionResultFromJson(Map<String, dynamic> json) =>
    _ExtractionResult(
      language: json['language'] as String?,
      summary: json['summary'] as String?,
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => ExtractedItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <ExtractedItem>[],
    );

Map<String, dynamic> _$ExtractionResultToJson(_ExtractionResult instance) =>
    <String, dynamic>{
      'language': instance.language,
      'summary': instance.summary,
      'items': instance.items,
    };
