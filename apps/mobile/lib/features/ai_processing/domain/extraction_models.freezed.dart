// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'extraction_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExtractedItem {

 ItemType get type; String get title; String? get description; String? get date; String? get time;@JsonKey(name: 'end_time') String? get endTime; String? get timezone; ItemPriority get priority; String? get category; String? get recurrence; String? get location; List<String> get people; List<String> get listItems; bool get requiresClarification; String? get clarificationQuestion; String? get sourceText;
/// Create a copy of ExtractedItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtractedItemCopyWith<ExtractedItem> get copyWith => _$ExtractedItemCopyWithImpl<ExtractedItem>(this as ExtractedItem, _$identity);

  /// Serializes this ExtractedItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExtractedItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtractedItem&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.time, _this.time) || other.time == _this.time)&&(identical(other.endTime, _this.endTime) || other.endTime == _this.endTime)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.priority, _this.priority) || other.priority == _this.priority)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.recurrence, _this.recurrence) || other.recurrence == _this.recurrence)&&(identical(other.location, _this.location) || other.location == _this.location)&&const DeepCollectionEquality().equals(other.people, _this.people)&&const DeepCollectionEquality().equals(other.listItems, _this.listItems)&&(identical(other.requiresClarification, _this.requiresClarification) || other.requiresClarification == _this.requiresClarification)&&(identical(other.clarificationQuestion, _this.clarificationQuestion) || other.clarificationQuestion == _this.clarificationQuestion)&&(identical(other.sourceText, _this.sourceText) || other.sourceText == _this.sourceText));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExtractedItem;
  return Object.hash(runtimeType,_this.type,_this.title,_this.description,_this.date,_this.time,_this.endTime,_this.timezone,_this.priority,_this.category,_this.recurrence,_this.location,const DeepCollectionEquality().hash(_this.people),const DeepCollectionEquality().hash(_this.listItems),_this.requiresClarification,_this.clarificationQuestion,_this.sourceText);
}

@override
String toString() {
  final _this = this as ExtractedItem;
  return 'ExtractedItem(type: ${_this.type}, title: ${_this.title}, description: ${_this.description}, date: ${_this.date}, time: ${_this.time}, endTime: ${_this.endTime}, timezone: ${_this.timezone}, priority: ${_this.priority}, category: ${_this.category}, recurrence: ${_this.recurrence}, location: ${_this.location}, people: ${_this.people}, listItems: ${_this.listItems}, requiresClarification: ${_this.requiresClarification}, clarificationQuestion: ${_this.clarificationQuestion}, sourceText: ${_this.sourceText})';
}


}

/// @nodoc
abstract mixin class $ExtractedItemCopyWith<$Res>  {
  factory $ExtractedItemCopyWith(ExtractedItem value, $Res Function(ExtractedItem) _then) = _$ExtractedItemCopyWithImpl;
@useResult
$Res call({
 ItemType type, String title, String? description, String? date, String? time,@JsonKey(name: 'end_time') String? endTime, String? timezone, ItemPriority priority, String? category, String? recurrence, String? location, List<String> people, List<String> listItems, bool requiresClarification, String? clarificationQuestion, String? sourceText
});




}
/// @nodoc
class _$ExtractedItemCopyWithImpl<$Res>
    implements $ExtractedItemCopyWith<$Res> {
  _$ExtractedItemCopyWithImpl(this._self, this._then);

  final ExtractedItem _self;
  final $Res Function(ExtractedItem) _then;

/// Create a copy of ExtractedItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? title = null,Object? description = freezed,Object? date = freezed,Object? time = freezed,Object? endTime = freezed,Object? timezone = freezed,Object? priority = null,Object? category = freezed,Object? recurrence = freezed,Object? location = freezed,Object? people = null,Object? listItems = null,Object? requiresClarification = null,Object? clarificationQuestion = freezed,Object? sourceText = freezed,}) {
  return _then(ExtractedItem(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as ItemType,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,time: freezed == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as String?,endTime: freezed == endTime ? _self.endTime : endTime // ignore: cast_nullable_to_non_nullable
as String?,timezone: freezed == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String?,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as ItemPriority,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,recurrence: freezed == recurrence ? _self.recurrence : recurrence // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,people: null == people ? _self.people : people // ignore: cast_nullable_to_non_nullable
as List<String>,listItems: null == listItems ? _self.listItems : listItems // ignore: cast_nullable_to_non_nullable
as List<String>,requiresClarification: null == requiresClarification ? _self.requiresClarification : requiresClarification // ignore: cast_nullable_to_non_nullable
as bool,clarificationQuestion: freezed == clarificationQuestion ? _self.clarificationQuestion : clarificationQuestion // ignore: cast_nullable_to_non_nullable
as String?,sourceText: freezed == sourceText ? _self.sourceText : sourceText // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtractedItem].
extension ExtractedItemPatterns on ExtractedItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtractedItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtractedItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtractedItem value)  $default,){
final _that = this;
switch (_that) {
case _ExtractedItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtractedItem value)?  $default,){
final _that = this;
switch (_that) {
case _ExtractedItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ItemType type,  String title,  String? description,  String? date,  String? time, @JsonKey(name: 'end_time')  String? endTime,  String? timezone,  ItemPriority priority,  String? category,  String? recurrence,  String? location,  List<String> people,  List<String> listItems,  bool requiresClarification,  String? clarificationQuestion,  String? sourceText)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtractedItem() when $default != null:
return $default(_that.type,_that.title,_that.description,_that.date,_that.time,_that.endTime,_that.timezone,_that.priority,_that.category,_that.recurrence,_that.location,_that.people,_that.listItems,_that.requiresClarification,_that.clarificationQuestion,_that.sourceText);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ItemType type,  String title,  String? description,  String? date,  String? time, @JsonKey(name: 'end_time')  String? endTime,  String? timezone,  ItemPriority priority,  String? category,  String? recurrence,  String? location,  List<String> people,  List<String> listItems,  bool requiresClarification,  String? clarificationQuestion,  String? sourceText)  $default,) {final _that = this;
switch (_that) {
case _ExtractedItem():
return $default(_that.type,_that.title,_that.description,_that.date,_that.time,_that.endTime,_that.timezone,_that.priority,_that.category,_that.recurrence,_that.location,_that.people,_that.listItems,_that.requiresClarification,_that.clarificationQuestion,_that.sourceText);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ItemType type,  String title,  String? description,  String? date,  String? time, @JsonKey(name: 'end_time')  String? endTime,  String? timezone,  ItemPriority priority,  String? category,  String? recurrence,  String? location,  List<String> people,  List<String> listItems,  bool requiresClarification,  String? clarificationQuestion,  String? sourceText)?  $default,) {final _that = this;
switch (_that) {
case _ExtractedItem() when $default != null:
return $default(_that.type,_that.title,_that.description,_that.date,_that.time,_that.endTime,_that.timezone,_that.priority,_that.category,_that.recurrence,_that.location,_that.people,_that.listItems,_that.requiresClarification,_that.clarificationQuestion,_that.sourceText);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: true)
class _ExtractedItem implements ExtractedItem {
  const _ExtractedItem({required this.type, required this.title, this.description, this.date, this.time, @JsonKey(name: 'end_time') this.endTime, this.timezone, this.priority = ItemPriority.none, this.category, this.recurrence, this.location,  List<String> people = const <String>[],  List<String> listItems = const <String>[], this.requiresClarification = false, this.clarificationQuestion, this.sourceText}): _people = people,_listItems = listItems;
  factory _ExtractedItem.fromJson(Map<String, dynamic> json) => _$ExtractedItemFromJson(json);

@override final  ItemType type;
@override final  String title;
@override final  String? description;
@override final  String? date;
@override final  String? time;
@override@JsonKey(name: 'end_time') final  String? endTime;
@override final  String? timezone;
@override@JsonKey() final  ItemPriority priority;
@override final  String? category;
@override final  String? recurrence;
@override final  String? location;
 final  List<String> _people;
@override@JsonKey() List<String> get people {
  if (_people is EqualUnmodifiableListView) return _people;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_people);
}

 final  List<String> _listItems;
@override@JsonKey() List<String> get listItems {
  if (_listItems is EqualUnmodifiableListView) return _listItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_listItems);
}

@override@JsonKey() final  bool requiresClarification;
@override final  String? clarificationQuestion;
@override final  String? sourceText;

/// Create a copy of ExtractedItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtractedItemCopyWith<_ExtractedItem> get copyWith => __$ExtractedItemCopyWithImpl<_ExtractedItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtractedItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtractedItem&&(identical(other.type, type) || other.type == type)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.date, date) || other.date == date)&&(identical(other.time, time) || other.time == time)&&(identical(other.endTime, endTime) || other.endTime == endTime)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.category, category) || other.category == category)&&(identical(other.recurrence, recurrence) || other.recurrence == recurrence)&&(identical(other.location, location) || other.location == location)&&const DeepCollectionEquality().equals(other.people, _people)&&const DeepCollectionEquality().equals(other.listItems, _listItems)&&(identical(other.requiresClarification, requiresClarification) || other.requiresClarification == requiresClarification)&&(identical(other.clarificationQuestion, clarificationQuestion) || other.clarificationQuestion == clarificationQuestion)&&(identical(other.sourceText, sourceText) || other.sourceText == sourceText));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,title,description,date,time,endTime,timezone,priority,category,recurrence,location,const DeepCollectionEquality().hash(_people),const DeepCollectionEquality().hash(_listItems),requiresClarification,clarificationQuestion,sourceText);
}

@override
String toString() {
    return 'ExtractedItem(type: $type, title: $title, description: $description, date: $date, time: $time, endTime: $endTime, timezone: $timezone, priority: $priority, category: $category, recurrence: $recurrence, location: $location, people: $people, listItems: $listItems, requiresClarification: $requiresClarification, clarificationQuestion: $clarificationQuestion, sourceText: $sourceText)';
}


}

/// @nodoc
abstract mixin class _$ExtractedItemCopyWith<$Res> implements $ExtractedItemCopyWith<$Res> {
  factory _$ExtractedItemCopyWith(_ExtractedItem value, $Res Function(_ExtractedItem) _then) = __$ExtractedItemCopyWithImpl;
@override @useResult
$Res call({
 ItemType type, String title, String? description, String? date, String? time,@JsonKey(name: 'end_time') String? endTime, String? timezone, ItemPriority priority, String? category, String? recurrence, String? location, List<String> people, List<String> listItems, bool requiresClarification, String? clarificationQuestion, String? sourceText
});




}
/// @nodoc
class __$ExtractedItemCopyWithImpl<$Res>
    implements _$ExtractedItemCopyWith<$Res> {
  __$ExtractedItemCopyWithImpl(this._self, this._then);

  final _ExtractedItem _self;
  final $Res Function(_ExtractedItem) _then;

/// Create a copy of ExtractedItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? title = null,Object? description = freezed,Object? date = freezed,Object? time = freezed,Object? endTime = freezed,Object? timezone = freezed,Object? priority = null,Object? category = freezed,Object? recurrence = freezed,Object? location = freezed,Object? people = null,Object? listItems = null,Object? requiresClarification = null,Object? clarificationQuestion = freezed,Object? sourceText = freezed,}) {
  return _then(_ExtractedItem(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as ItemType,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,date: freezed == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String?,time: freezed == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as String?,endTime: freezed == endTime ? _self.endTime : endTime // ignore: cast_nullable_to_non_nullable
as String?,timezone: freezed == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String?,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as ItemPriority,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,recurrence: freezed == recurrence ? _self.recurrence : recurrence // ignore: cast_nullable_to_non_nullable
as String?,location: freezed == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as String?,people: null == people ? _self._people : people // ignore: cast_nullable_to_non_nullable
as List<String>,listItems: null == listItems ? _self._listItems : listItems // ignore: cast_nullable_to_non_nullable
as List<String>,requiresClarification: null == requiresClarification ? _self.requiresClarification : requiresClarification // ignore: cast_nullable_to_non_nullable
as bool,clarificationQuestion: freezed == clarificationQuestion ? _self.clarificationQuestion : clarificationQuestion // ignore: cast_nullable_to_non_nullable
as String?,sourceText: freezed == sourceText ? _self.sourceText : sourceText // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ExtractionResult {

 String? get language; String? get summary; List<ExtractedItem> get items;
/// Create a copy of ExtractionResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtractionResultCopyWith<ExtractionResult> get copyWith => _$ExtractionResultCopyWithImpl<ExtractionResult>(this as ExtractionResult, _$identity);

  /// Serializes this ExtractionResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExtractionResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtractionResult&&(identical(other.language, _this.language) || other.language == _this.language)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExtractionResult;
  return Object.hash(runtimeType,_this.language,_this.summary,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as ExtractionResult;
  return 'ExtractionResult(language: ${_this.language}, summary: ${_this.summary}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $ExtractionResultCopyWith<$Res>  {
  factory $ExtractionResultCopyWith(ExtractionResult value, $Res Function(ExtractionResult) _then) = _$ExtractionResultCopyWithImpl;
@useResult
$Res call({
 String? language, String? summary, List<ExtractedItem> items
});




}
/// @nodoc
class _$ExtractionResultCopyWithImpl<$Res>
    implements $ExtractionResultCopyWith<$Res> {
  _$ExtractionResultCopyWithImpl(this._self, this._then);

  final ExtractionResult _self;
  final $Res Function(ExtractionResult) _then;

/// Create a copy of ExtractionResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? language = freezed,Object? summary = freezed,Object? items = null,}) {
  return _then(ExtractionResult(
language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtractionResult].
extension ExtractionResultPatterns on ExtractionResult {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtractionResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtractionResult() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtractionResult value)  $default,){
final _that = this;
switch (_that) {
case _ExtractionResult():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtractionResult value)?  $default,){
final _that = this;
switch (_that) {
case _ExtractionResult() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? language,  String? summary,  List<ExtractedItem> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtractionResult() when $default != null:
return $default(_that.language,_that.summary,_that.items);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? language,  String? summary,  List<ExtractedItem> items)  $default,) {final _that = this;
switch (_that) {
case _ExtractionResult():
return $default(_that.language,_that.summary,_that.items);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? language,  String? summary,  List<ExtractedItem> items)?  $default,) {final _that = this;
switch (_that) {
case _ExtractionResult() when $default != null:
return $default(_that.language,_that.summary,_that.items);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _ExtractionResult implements ExtractionResult {
  const _ExtractionResult({this.language, this.summary,  List<ExtractedItem> items = const <ExtractedItem>[]}): _items = items;
  factory _ExtractionResult.fromJson(Map<String, dynamic> json) => _$ExtractionResultFromJson(json);

@override final  String? language;
@override final  String? summary;
 final  List<ExtractedItem> _items;
@override@JsonKey() List<ExtractedItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of ExtractionResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtractionResultCopyWith<_ExtractionResult> get copyWith => __$ExtractionResultCopyWithImpl<_ExtractionResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtractionResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtractionResult&&(identical(other.language, language) || other.language == language)&&(identical(other.summary, summary) || other.summary == summary)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,language,summary,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'ExtractionResult(language: $language, summary: $summary, items: $items)';
}


}

/// @nodoc
abstract mixin class _$ExtractionResultCopyWith<$Res> implements $ExtractionResultCopyWith<$Res> {
  factory _$ExtractionResultCopyWith(_ExtractionResult value, $Res Function(_ExtractionResult) _then) = __$ExtractionResultCopyWithImpl;
@override @useResult
$Res call({
 String? language, String? summary, List<ExtractedItem> items
});




}
/// @nodoc
class __$ExtractionResultCopyWithImpl<$Res>
    implements _$ExtractionResultCopyWith<$Res> {
  __$ExtractionResultCopyWithImpl(this._self, this._then);

  final _ExtractionResult _self;
  final $Res Function(_ExtractionResult) _then;

/// Create a copy of ExtractionResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? language = freezed,Object? summary = freezed,Object? items = null,}) {
  return _then(_ExtractionResult(
language: freezed == language ? _self.language : language // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedItem>,
  ));
}


}

// dart format on
