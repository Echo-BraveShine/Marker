// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'check_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DocumentCheckState {

 bool get busy; CheckReport? get report; bool get failed; bool get cancelled;
/// Create a copy of DocumentCheckState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DocumentCheckStateCopyWith<DocumentCheckState> get copyWith => _$DocumentCheckStateCopyWithImpl<DocumentCheckState>(this as DocumentCheckState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DocumentCheckState&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.report, report) || other.report == report)&&(identical(other.failed, failed) || other.failed == failed)&&(identical(other.cancelled, cancelled) || other.cancelled == cancelled));
}


@override
int get hashCode => Object.hash(runtimeType,busy,report,failed,cancelled);

@override
String toString() {
  return 'DocumentCheckState(busy: $busy, report: $report, failed: $failed, cancelled: $cancelled)';
}


}

/// @nodoc
abstract mixin class $DocumentCheckStateCopyWith<$Res>  {
  factory $DocumentCheckStateCopyWith(DocumentCheckState value, $Res Function(DocumentCheckState) _then) = _$DocumentCheckStateCopyWithImpl;
@useResult
$Res call({
 bool busy, CheckReport? report, bool failed, bool cancelled
});




}
/// @nodoc
class _$DocumentCheckStateCopyWithImpl<$Res>
    implements $DocumentCheckStateCopyWith<$Res> {
  _$DocumentCheckStateCopyWithImpl(this._self, this._then);

  final DocumentCheckState _self;
  final $Res Function(DocumentCheckState) _then;

/// Create a copy of DocumentCheckState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? busy = null,Object? report = freezed,Object? failed = null,Object? cancelled = null,}) {
  return _then(_self.copyWith(
busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,report: freezed == report ? _self.report : report // ignore: cast_nullable_to_non_nullable
as CheckReport?,failed: null == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as bool,cancelled: null == cancelled ? _self.cancelled : cancelled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [DocumentCheckState].
extension DocumentCheckStatePatterns on DocumentCheckState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DocumentCheckState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DocumentCheckState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DocumentCheckState value)  $default,){
final _that = this;
switch (_that) {
case _DocumentCheckState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DocumentCheckState value)?  $default,){
final _that = this;
switch (_that) {
case _DocumentCheckState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool busy,  CheckReport? report,  bool failed,  bool cancelled)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DocumentCheckState() when $default != null:
return $default(_that.busy,_that.report,_that.failed,_that.cancelled);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool busy,  CheckReport? report,  bool failed,  bool cancelled)  $default,) {final _that = this;
switch (_that) {
case _DocumentCheckState():
return $default(_that.busy,_that.report,_that.failed,_that.cancelled);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool busy,  CheckReport? report,  bool failed,  bool cancelled)?  $default,) {final _that = this;
switch (_that) {
case _DocumentCheckState() when $default != null:
return $default(_that.busy,_that.report,_that.failed,_that.cancelled);case _:
  return null;

}
}

}

/// @nodoc


class _DocumentCheckState implements DocumentCheckState {
  const _DocumentCheckState({this.busy = false, this.report, this.failed = false, this.cancelled = false});
  

@override@JsonKey() final  bool busy;
@override final  CheckReport? report;
@override@JsonKey() final  bool failed;
@override@JsonKey() final  bool cancelled;

/// Create a copy of DocumentCheckState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DocumentCheckStateCopyWith<_DocumentCheckState> get copyWith => __$DocumentCheckStateCopyWithImpl<_DocumentCheckState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DocumentCheckState&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.report, report) || other.report == report)&&(identical(other.failed, failed) || other.failed == failed)&&(identical(other.cancelled, cancelled) || other.cancelled == cancelled));
}


@override
int get hashCode => Object.hash(runtimeType,busy,report,failed,cancelled);

@override
String toString() {
  return 'DocumentCheckState(busy: $busy, report: $report, failed: $failed, cancelled: $cancelled)';
}


}

/// @nodoc
abstract mixin class _$DocumentCheckStateCopyWith<$Res> implements $DocumentCheckStateCopyWith<$Res> {
  factory _$DocumentCheckStateCopyWith(_DocumentCheckState value, $Res Function(_DocumentCheckState) _then) = __$DocumentCheckStateCopyWithImpl;
@override @useResult
$Res call({
 bool busy, CheckReport? report, bool failed, bool cancelled
});




}
/// @nodoc
class __$DocumentCheckStateCopyWithImpl<$Res>
    implements _$DocumentCheckStateCopyWith<$Res> {
  __$DocumentCheckStateCopyWithImpl(this._self, this._then);

  final _DocumentCheckState _self;
  final $Res Function(_DocumentCheckState) _then;

/// Create a copy of DocumentCheckState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? busy = null,Object? report = freezed,Object? failed = null,Object? cancelled = null,}) {
  return _then(_DocumentCheckState(
busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,report: freezed == report ? _self.report : report // ignore: cast_nullable_to_non_nullable
as CheckReport?,failed: null == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as bool,cancelled: null == cancelled ? _self.cancelled : cancelled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
