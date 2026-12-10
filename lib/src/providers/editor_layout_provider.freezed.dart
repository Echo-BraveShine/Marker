// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'editor_layout_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EditorLayoutState {

 double get fontSize; bool get serif; int get mode; bool get toolbarExpanded; double get ratio;
/// Create a copy of EditorLayoutState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EditorLayoutStateCopyWith<EditorLayoutState> get copyWith => _$EditorLayoutStateCopyWithImpl<EditorLayoutState>(this as EditorLayoutState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EditorLayoutState&&(identical(other.fontSize, fontSize) || other.fontSize == fontSize)&&(identical(other.serif, serif) || other.serif == serif)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.toolbarExpanded, toolbarExpanded) || other.toolbarExpanded == toolbarExpanded)&&(identical(other.ratio, ratio) || other.ratio == ratio));
}


@override
int get hashCode => Object.hash(runtimeType,fontSize,serif,mode,toolbarExpanded,ratio);

@override
String toString() {
  return 'EditorLayoutState(fontSize: $fontSize, serif: $serif, mode: $mode, toolbarExpanded: $toolbarExpanded, ratio: $ratio)';
}


}

/// @nodoc
abstract mixin class $EditorLayoutStateCopyWith<$Res>  {
  factory $EditorLayoutStateCopyWith(EditorLayoutState value, $Res Function(EditorLayoutState) _then) = _$EditorLayoutStateCopyWithImpl;
@useResult
$Res call({
 double fontSize, bool serif, int mode, bool toolbarExpanded, double ratio
});




}
/// @nodoc
class _$EditorLayoutStateCopyWithImpl<$Res>
    implements $EditorLayoutStateCopyWith<$Res> {
  _$EditorLayoutStateCopyWithImpl(this._self, this._then);

  final EditorLayoutState _self;
  final $Res Function(EditorLayoutState) _then;

/// Create a copy of EditorLayoutState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontSize = null,Object? serif = null,Object? mode = null,Object? toolbarExpanded = null,Object? ratio = null,}) {
  return _then(_self.copyWith(
fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,serif: null == serif ? _self.serif : serif // ignore: cast_nullable_to_non_nullable
as bool,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as int,toolbarExpanded: null == toolbarExpanded ? _self.toolbarExpanded : toolbarExpanded // ignore: cast_nullable_to_non_nullable
as bool,ratio: null == ratio ? _self.ratio : ratio // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [EditorLayoutState].
extension EditorLayoutStatePatterns on EditorLayoutState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EditorLayoutState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EditorLayoutState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EditorLayoutState value)  $default,){
final _that = this;
switch (_that) {
case _EditorLayoutState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EditorLayoutState value)?  $default,){
final _that = this;
switch (_that) {
case _EditorLayoutState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double fontSize,  bool serif,  int mode,  bool toolbarExpanded,  double ratio)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EditorLayoutState() when $default != null:
return $default(_that.fontSize,_that.serif,_that.mode,_that.toolbarExpanded,_that.ratio);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double fontSize,  bool serif,  int mode,  bool toolbarExpanded,  double ratio)  $default,) {final _that = this;
switch (_that) {
case _EditorLayoutState():
return $default(_that.fontSize,_that.serif,_that.mode,_that.toolbarExpanded,_that.ratio);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double fontSize,  bool serif,  int mode,  bool toolbarExpanded,  double ratio)?  $default,) {final _that = this;
switch (_that) {
case _EditorLayoutState() when $default != null:
return $default(_that.fontSize,_that.serif,_that.mode,_that.toolbarExpanded,_that.ratio);case _:
  return null;

}
}

}

/// @nodoc


class _EditorLayoutState implements EditorLayoutState {
  const _EditorLayoutState({this.fontSize = 14, this.serif = false, this.mode = 1, this.toolbarExpanded = false, this.ratio = .5});
  

@override@JsonKey() final  double fontSize;
@override@JsonKey() final  bool serif;
@override@JsonKey() final  int mode;
@override@JsonKey() final  bool toolbarExpanded;
@override@JsonKey() final  double ratio;

/// Create a copy of EditorLayoutState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EditorLayoutStateCopyWith<_EditorLayoutState> get copyWith => __$EditorLayoutStateCopyWithImpl<_EditorLayoutState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EditorLayoutState&&(identical(other.fontSize, fontSize) || other.fontSize == fontSize)&&(identical(other.serif, serif) || other.serif == serif)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.toolbarExpanded, toolbarExpanded) || other.toolbarExpanded == toolbarExpanded)&&(identical(other.ratio, ratio) || other.ratio == ratio));
}


@override
int get hashCode => Object.hash(runtimeType,fontSize,serif,mode,toolbarExpanded,ratio);

@override
String toString() {
  return 'EditorLayoutState(fontSize: $fontSize, serif: $serif, mode: $mode, toolbarExpanded: $toolbarExpanded, ratio: $ratio)';
}


}

/// @nodoc
abstract mixin class _$EditorLayoutStateCopyWith<$Res> implements $EditorLayoutStateCopyWith<$Res> {
  factory _$EditorLayoutStateCopyWith(_EditorLayoutState value, $Res Function(_EditorLayoutState) _then) = __$EditorLayoutStateCopyWithImpl;
@override @useResult
$Res call({
 double fontSize, bool serif, int mode, bool toolbarExpanded, double ratio
});




}
/// @nodoc
class __$EditorLayoutStateCopyWithImpl<$Res>
    implements _$EditorLayoutStateCopyWith<$Res> {
  __$EditorLayoutStateCopyWithImpl(this._self, this._then);

  final _EditorLayoutState _self;
  final $Res Function(_EditorLayoutState) _then;

/// Create a copy of EditorLayoutState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontSize = null,Object? serif = null,Object? mode = null,Object? toolbarExpanded = null,Object? ratio = null,}) {
  return _then(_EditorLayoutState(
fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,serif: null == serif ? _self.serif : serif // ignore: cast_nullable_to_non_nullable
as bool,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as int,toolbarExpanded: null == toolbarExpanded ? _self.toolbarExpanded : toolbarExpanded // ignore: cast_nullable_to_non_nullable
as bool,ratio: null == ratio ? _self.ratio : ratio // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
