// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'editor_search_state_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EditorSearchState {

 bool get searchVisible; bool get replaceVisible; String get searchQuery; String get replacement; bool get searchCaseSensitive; bool get searchRegex; bool get searchWholeWord;
/// Create a copy of EditorSearchState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EditorSearchStateCopyWith<EditorSearchState> get copyWith => _$EditorSearchStateCopyWithImpl<EditorSearchState>(this as EditorSearchState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EditorSearchState&&(identical(other.searchVisible, searchVisible) || other.searchVisible == searchVisible)&&(identical(other.replaceVisible, replaceVisible) || other.replaceVisible == replaceVisible)&&(identical(other.searchQuery, searchQuery) || other.searchQuery == searchQuery)&&(identical(other.replacement, replacement) || other.replacement == replacement)&&(identical(other.searchCaseSensitive, searchCaseSensitive) || other.searchCaseSensitive == searchCaseSensitive)&&(identical(other.searchRegex, searchRegex) || other.searchRegex == searchRegex)&&(identical(other.searchWholeWord, searchWholeWord) || other.searchWholeWord == searchWholeWord));
}


@override
int get hashCode => Object.hash(runtimeType,searchVisible,replaceVisible,searchQuery,replacement,searchCaseSensitive,searchRegex,searchWholeWord);

@override
String toString() {
  return 'EditorSearchState(searchVisible: $searchVisible, replaceVisible: $replaceVisible, searchQuery: $searchQuery, replacement: $replacement, searchCaseSensitive: $searchCaseSensitive, searchRegex: $searchRegex, searchWholeWord: $searchWholeWord)';
}


}

/// @nodoc
abstract mixin class $EditorSearchStateCopyWith<$Res>  {
  factory $EditorSearchStateCopyWith(EditorSearchState value, $Res Function(EditorSearchState) _then) = _$EditorSearchStateCopyWithImpl;
@useResult
$Res call({
 bool searchVisible, bool replaceVisible, String searchQuery, String replacement, bool searchCaseSensitive, bool searchRegex, bool searchWholeWord
});




}
/// @nodoc
class _$EditorSearchStateCopyWithImpl<$Res>
    implements $EditorSearchStateCopyWith<$Res> {
  _$EditorSearchStateCopyWithImpl(this._self, this._then);

  final EditorSearchState _self;
  final $Res Function(EditorSearchState) _then;

/// Create a copy of EditorSearchState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? searchVisible = null,Object? replaceVisible = null,Object? searchQuery = null,Object? replacement = null,Object? searchCaseSensitive = null,Object? searchRegex = null,Object? searchWholeWord = null,}) {
  return _then(_self.copyWith(
searchVisible: null == searchVisible ? _self.searchVisible : searchVisible // ignore: cast_nullable_to_non_nullable
as bool,replaceVisible: null == replaceVisible ? _self.replaceVisible : replaceVisible // ignore: cast_nullable_to_non_nullable
as bool,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,replacement: null == replacement ? _self.replacement : replacement // ignore: cast_nullable_to_non_nullable
as String,searchCaseSensitive: null == searchCaseSensitive ? _self.searchCaseSensitive : searchCaseSensitive // ignore: cast_nullable_to_non_nullable
as bool,searchRegex: null == searchRegex ? _self.searchRegex : searchRegex // ignore: cast_nullable_to_non_nullable
as bool,searchWholeWord: null == searchWholeWord ? _self.searchWholeWord : searchWholeWord // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [EditorSearchState].
extension EditorSearchStatePatterns on EditorSearchState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EditorSearchState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EditorSearchState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EditorSearchState value)  $default,){
final _that = this;
switch (_that) {
case _EditorSearchState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EditorSearchState value)?  $default,){
final _that = this;
switch (_that) {
case _EditorSearchState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool searchVisible,  bool replaceVisible,  String searchQuery,  String replacement,  bool searchCaseSensitive,  bool searchRegex,  bool searchWholeWord)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EditorSearchState() when $default != null:
return $default(_that.searchVisible,_that.replaceVisible,_that.searchQuery,_that.replacement,_that.searchCaseSensitive,_that.searchRegex,_that.searchWholeWord);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool searchVisible,  bool replaceVisible,  String searchQuery,  String replacement,  bool searchCaseSensitive,  bool searchRegex,  bool searchWholeWord)  $default,) {final _that = this;
switch (_that) {
case _EditorSearchState():
return $default(_that.searchVisible,_that.replaceVisible,_that.searchQuery,_that.replacement,_that.searchCaseSensitive,_that.searchRegex,_that.searchWholeWord);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool searchVisible,  bool replaceVisible,  String searchQuery,  String replacement,  bool searchCaseSensitive,  bool searchRegex,  bool searchWholeWord)?  $default,) {final _that = this;
switch (_that) {
case _EditorSearchState() when $default != null:
return $default(_that.searchVisible,_that.replaceVisible,_that.searchQuery,_that.replacement,_that.searchCaseSensitive,_that.searchRegex,_that.searchWholeWord);case _:
  return null;

}
}

}

/// @nodoc


class _EditorSearchState implements EditorSearchState {
  const _EditorSearchState({this.searchVisible = false, this.replaceVisible = false, this.searchQuery = '', this.replacement = '', this.searchCaseSensitive = false, this.searchRegex = false, this.searchWholeWord = false});
  

@override@JsonKey() final  bool searchVisible;
@override@JsonKey() final  bool replaceVisible;
@override@JsonKey() final  String searchQuery;
@override@JsonKey() final  String replacement;
@override@JsonKey() final  bool searchCaseSensitive;
@override@JsonKey() final  bool searchRegex;
@override@JsonKey() final  bool searchWholeWord;

/// Create a copy of EditorSearchState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EditorSearchStateCopyWith<_EditorSearchState> get copyWith => __$EditorSearchStateCopyWithImpl<_EditorSearchState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EditorSearchState&&(identical(other.searchVisible, searchVisible) || other.searchVisible == searchVisible)&&(identical(other.replaceVisible, replaceVisible) || other.replaceVisible == replaceVisible)&&(identical(other.searchQuery, searchQuery) || other.searchQuery == searchQuery)&&(identical(other.replacement, replacement) || other.replacement == replacement)&&(identical(other.searchCaseSensitive, searchCaseSensitive) || other.searchCaseSensitive == searchCaseSensitive)&&(identical(other.searchRegex, searchRegex) || other.searchRegex == searchRegex)&&(identical(other.searchWholeWord, searchWholeWord) || other.searchWholeWord == searchWholeWord));
}


@override
int get hashCode => Object.hash(runtimeType,searchVisible,replaceVisible,searchQuery,replacement,searchCaseSensitive,searchRegex,searchWholeWord);

@override
String toString() {
  return 'EditorSearchState(searchVisible: $searchVisible, replaceVisible: $replaceVisible, searchQuery: $searchQuery, replacement: $replacement, searchCaseSensitive: $searchCaseSensitive, searchRegex: $searchRegex, searchWholeWord: $searchWholeWord)';
}


}

/// @nodoc
abstract mixin class _$EditorSearchStateCopyWith<$Res> implements $EditorSearchStateCopyWith<$Res> {
  factory _$EditorSearchStateCopyWith(_EditorSearchState value, $Res Function(_EditorSearchState) _then) = __$EditorSearchStateCopyWithImpl;
@override @useResult
$Res call({
 bool searchVisible, bool replaceVisible, String searchQuery, String replacement, bool searchCaseSensitive, bool searchRegex, bool searchWholeWord
});




}
/// @nodoc
class __$EditorSearchStateCopyWithImpl<$Res>
    implements _$EditorSearchStateCopyWith<$Res> {
  __$EditorSearchStateCopyWithImpl(this._self, this._then);

  final _EditorSearchState _self;
  final $Res Function(_EditorSearchState) _then;

/// Create a copy of EditorSearchState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? searchVisible = null,Object? replaceVisible = null,Object? searchQuery = null,Object? replacement = null,Object? searchCaseSensitive = null,Object? searchRegex = null,Object? searchWholeWord = null,}) {
  return _then(_EditorSearchState(
searchVisible: null == searchVisible ? _self.searchVisible : searchVisible // ignore: cast_nullable_to_non_nullable
as bool,replaceVisible: null == replaceVisible ? _self.replaceVisible : replaceVisible // ignore: cast_nullable_to_non_nullable
as bool,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,replacement: null == replacement ? _self.replacement : replacement // ignore: cast_nullable_to_non_nullable
as String,searchCaseSensitive: null == searchCaseSensitive ? _self.searchCaseSensitive : searchCaseSensitive // ignore: cast_nullable_to_non_nullable
as bool,searchRegex: null == searchRegex ? _self.searchRegex : searchRegex // ignore: cast_nullable_to_non_nullable
as bool,searchWholeWord: null == searchWholeWord ? _self.searchWholeWord : searchWholeWord // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
