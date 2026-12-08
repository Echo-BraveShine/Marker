// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'document_session_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DocumentSession {

 int get base; int get extent; int get editorAnchor; double get editorInset; int get previewLine; double get previewInset; int get mode; double get ratio;
/// Create a copy of DocumentSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DocumentSessionCopyWith<DocumentSession> get copyWith => _$DocumentSessionCopyWithImpl<DocumentSession>(this as DocumentSession, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DocumentSession&&(identical(other.base, base) || other.base == base)&&(identical(other.extent, extent) || other.extent == extent)&&(identical(other.editorAnchor, editorAnchor) || other.editorAnchor == editorAnchor)&&(identical(other.editorInset, editorInset) || other.editorInset == editorInset)&&(identical(other.previewLine, previewLine) || other.previewLine == previewLine)&&(identical(other.previewInset, previewInset) || other.previewInset == previewInset)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.ratio, ratio) || other.ratio == ratio));
}


@override
int get hashCode => Object.hash(runtimeType,base,extent,editorAnchor,editorInset,previewLine,previewInset,mode,ratio);

@override
String toString() {
  return 'DocumentSession(base: $base, extent: $extent, editorAnchor: $editorAnchor, editorInset: $editorInset, previewLine: $previewLine, previewInset: $previewInset, mode: $mode, ratio: $ratio)';
}


}

/// @nodoc
abstract mixin class $DocumentSessionCopyWith<$Res>  {
  factory $DocumentSessionCopyWith(DocumentSession value, $Res Function(DocumentSession) _then) = _$DocumentSessionCopyWithImpl;
@useResult
$Res call({
 int base, int extent, int editorAnchor, double editorInset, int previewLine, double previewInset, int mode, double ratio
});




}
/// @nodoc
class _$DocumentSessionCopyWithImpl<$Res>
    implements $DocumentSessionCopyWith<$Res> {
  _$DocumentSessionCopyWithImpl(this._self, this._then);

  final DocumentSession _self;
  final $Res Function(DocumentSession) _then;

/// Create a copy of DocumentSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? base = null,Object? extent = null,Object? editorAnchor = null,Object? editorInset = null,Object? previewLine = null,Object? previewInset = null,Object? mode = null,Object? ratio = null,}) {
  return _then(_self.copyWith(
base: null == base ? _self.base : base // ignore: cast_nullable_to_non_nullable
as int,extent: null == extent ? _self.extent : extent // ignore: cast_nullable_to_non_nullable
as int,editorAnchor: null == editorAnchor ? _self.editorAnchor : editorAnchor // ignore: cast_nullable_to_non_nullable
as int,editorInset: null == editorInset ? _self.editorInset : editorInset // ignore: cast_nullable_to_non_nullable
as double,previewLine: null == previewLine ? _self.previewLine : previewLine // ignore: cast_nullable_to_non_nullable
as int,previewInset: null == previewInset ? _self.previewInset : previewInset // ignore: cast_nullable_to_non_nullable
as double,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as int,ratio: null == ratio ? _self.ratio : ratio // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [DocumentSession].
extension DocumentSessionPatterns on DocumentSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DocumentSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DocumentSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DocumentSession value)  $default,){
final _that = this;
switch (_that) {
case _DocumentSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DocumentSession value)?  $default,){
final _that = this;
switch (_that) {
case _DocumentSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int base,  int extent,  int editorAnchor,  double editorInset,  int previewLine,  double previewInset,  int mode,  double ratio)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DocumentSession() when $default != null:
return $default(_that.base,_that.extent,_that.editorAnchor,_that.editorInset,_that.previewLine,_that.previewInset,_that.mode,_that.ratio);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int base,  int extent,  int editorAnchor,  double editorInset,  int previewLine,  double previewInset,  int mode,  double ratio)  $default,) {final _that = this;
switch (_that) {
case _DocumentSession():
return $default(_that.base,_that.extent,_that.editorAnchor,_that.editorInset,_that.previewLine,_that.previewInset,_that.mode,_that.ratio);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int base,  int extent,  int editorAnchor,  double editorInset,  int previewLine,  double previewInset,  int mode,  double ratio)?  $default,) {final _that = this;
switch (_that) {
case _DocumentSession() when $default != null:
return $default(_that.base,_that.extent,_that.editorAnchor,_that.editorInset,_that.previewLine,_that.previewInset,_that.mode,_that.ratio);case _:
  return null;

}
}

}

/// @nodoc


class _DocumentSession implements DocumentSession {
  const _DocumentSession({this.base = 0, this.extent = 0, this.editorAnchor = 0, this.editorInset = 0, this.previewLine = 0, this.previewInset = 0, this.mode = 1, this.ratio = .5});
  

@override@JsonKey() final  int base;
@override@JsonKey() final  int extent;
@override@JsonKey() final  int editorAnchor;
@override@JsonKey() final  double editorInset;
@override@JsonKey() final  int previewLine;
@override@JsonKey() final  double previewInset;
@override@JsonKey() final  int mode;
@override@JsonKey() final  double ratio;

/// Create a copy of DocumentSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DocumentSessionCopyWith<_DocumentSession> get copyWith => __$DocumentSessionCopyWithImpl<_DocumentSession>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DocumentSession&&(identical(other.base, base) || other.base == base)&&(identical(other.extent, extent) || other.extent == extent)&&(identical(other.editorAnchor, editorAnchor) || other.editorAnchor == editorAnchor)&&(identical(other.editorInset, editorInset) || other.editorInset == editorInset)&&(identical(other.previewLine, previewLine) || other.previewLine == previewLine)&&(identical(other.previewInset, previewInset) || other.previewInset == previewInset)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.ratio, ratio) || other.ratio == ratio));
}


@override
int get hashCode => Object.hash(runtimeType,base,extent,editorAnchor,editorInset,previewLine,previewInset,mode,ratio);

@override
String toString() {
  return 'DocumentSession(base: $base, extent: $extent, editorAnchor: $editorAnchor, editorInset: $editorInset, previewLine: $previewLine, previewInset: $previewInset, mode: $mode, ratio: $ratio)';
}


}

/// @nodoc
abstract mixin class _$DocumentSessionCopyWith<$Res> implements $DocumentSessionCopyWith<$Res> {
  factory _$DocumentSessionCopyWith(_DocumentSession value, $Res Function(_DocumentSession) _then) = __$DocumentSessionCopyWithImpl;
@override @useResult
$Res call({
 int base, int extent, int editorAnchor, double editorInset, int previewLine, double previewInset, int mode, double ratio
});




}
/// @nodoc
class __$DocumentSessionCopyWithImpl<$Res>
    implements _$DocumentSessionCopyWith<$Res> {
  __$DocumentSessionCopyWithImpl(this._self, this._then);

  final _DocumentSession _self;
  final $Res Function(_DocumentSession) _then;

/// Create a copy of DocumentSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? base = null,Object? extent = null,Object? editorAnchor = null,Object? editorInset = null,Object? previewLine = null,Object? previewInset = null,Object? mode = null,Object? ratio = null,}) {
  return _then(_DocumentSession(
base: null == base ? _self.base : base // ignore: cast_nullable_to_non_nullable
as int,extent: null == extent ? _self.extent : extent // ignore: cast_nullable_to_non_nullable
as int,editorAnchor: null == editorAnchor ? _self.editorAnchor : editorAnchor // ignore: cast_nullable_to_non_nullable
as int,editorInset: null == editorInset ? _self.editorInset : editorInset // ignore: cast_nullable_to_non_nullable
as double,previewLine: null == previewLine ? _self.previewLine : previewLine // ignore: cast_nullable_to_non_nullable
as int,previewInset: null == previewInset ? _self.previewInset : previewInset // ignore: cast_nullable_to_non_nullable
as double,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as int,ratio: null == ratio ? _self.ratio : ratio // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
