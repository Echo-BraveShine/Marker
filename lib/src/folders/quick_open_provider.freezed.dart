// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quick_open_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$QuickOpenQuery {

 String get text; int get selected;
/// Create a copy of QuickOpenQuery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuickOpenQueryCopyWith<QuickOpenQuery> get copyWith => _$QuickOpenQueryCopyWithImpl<QuickOpenQuery>(this as QuickOpenQuery, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuickOpenQuery&&(identical(other.text, text) || other.text == text)&&(identical(other.selected, selected) || other.selected == selected));
}


@override
int get hashCode => Object.hash(runtimeType,text,selected);

@override
String toString() {
  return 'QuickOpenQuery(text: $text, selected: $selected)';
}


}

/// @nodoc
abstract mixin class $QuickOpenQueryCopyWith<$Res>  {
  factory $QuickOpenQueryCopyWith(QuickOpenQuery value, $Res Function(QuickOpenQuery) _then) = _$QuickOpenQueryCopyWithImpl;
@useResult
$Res call({
 String text, int selected
});




}
/// @nodoc
class _$QuickOpenQueryCopyWithImpl<$Res>
    implements $QuickOpenQueryCopyWith<$Res> {
  _$QuickOpenQueryCopyWithImpl(this._self, this._then);

  final QuickOpenQuery _self;
  final $Res Function(QuickOpenQuery) _then;

/// Create a copy of QuickOpenQuery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? selected = null,}) {
  return _then(_self.copyWith(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,selected: null == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [QuickOpenQuery].
extension QuickOpenQueryPatterns on QuickOpenQuery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuickOpenQuery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuickOpenQuery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuickOpenQuery value)  $default,){
final _that = this;
switch (_that) {
case _QuickOpenQuery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuickOpenQuery value)?  $default,){
final _that = this;
switch (_that) {
case _QuickOpenQuery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  int selected)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuickOpenQuery() when $default != null:
return $default(_that.text,_that.selected);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  int selected)  $default,) {final _that = this;
switch (_that) {
case _QuickOpenQuery():
return $default(_that.text,_that.selected);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  int selected)?  $default,) {final _that = this;
switch (_that) {
case _QuickOpenQuery() when $default != null:
return $default(_that.text,_that.selected);case _:
  return null;

}
}

}

/// @nodoc


class _QuickOpenQuery implements QuickOpenQuery {
  const _QuickOpenQuery({this.text = '', this.selected = 0});
  

@override@JsonKey() final  String text;
@override@JsonKey() final  int selected;

/// Create a copy of QuickOpenQuery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuickOpenQueryCopyWith<_QuickOpenQuery> get copyWith => __$QuickOpenQueryCopyWithImpl<_QuickOpenQuery>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuickOpenQuery&&(identical(other.text, text) || other.text == text)&&(identical(other.selected, selected) || other.selected == selected));
}


@override
int get hashCode => Object.hash(runtimeType,text,selected);

@override
String toString() {
  return 'QuickOpenQuery(text: $text, selected: $selected)';
}


}

/// @nodoc
abstract mixin class _$QuickOpenQueryCopyWith<$Res> implements $QuickOpenQueryCopyWith<$Res> {
  factory _$QuickOpenQueryCopyWith(_QuickOpenQuery value, $Res Function(_QuickOpenQuery) _then) = __$QuickOpenQueryCopyWithImpl;
@override @useResult
$Res call({
 String text, int selected
});




}
/// @nodoc
class __$QuickOpenQueryCopyWithImpl<$Res>
    implements _$QuickOpenQueryCopyWith<$Res> {
  __$QuickOpenQueryCopyWithImpl(this._self, this._then);

  final _QuickOpenQuery _self;
  final $Res Function(_QuickOpenQuery) _then;

/// Create a copy of QuickOpenQuery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? selected = null,}) {
  return _then(_QuickOpenQuery(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,selected: null == selected ? _self.selected : selected // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
