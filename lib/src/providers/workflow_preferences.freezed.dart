// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workflow_preferences.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkflowPreferences {

 bool get writing; bool get smartTyping; bool get typewriter; bool get paragraphFocus; bool get compressImports; int get maxImageSide; int get imageQuality; ExportStyle get exportStyle;
/// Create a copy of WorkflowPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkflowPreferencesCopyWith<WorkflowPreferences> get copyWith => _$WorkflowPreferencesCopyWithImpl<WorkflowPreferences>(this as WorkflowPreferences, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkflowPreferences&&(identical(other.writing, writing) || other.writing == writing)&&(identical(other.smartTyping, smartTyping) || other.smartTyping == smartTyping)&&(identical(other.typewriter, typewriter) || other.typewriter == typewriter)&&(identical(other.paragraphFocus, paragraphFocus) || other.paragraphFocus == paragraphFocus)&&(identical(other.compressImports, compressImports) || other.compressImports == compressImports)&&(identical(other.maxImageSide, maxImageSide) || other.maxImageSide == maxImageSide)&&(identical(other.imageQuality, imageQuality) || other.imageQuality == imageQuality)&&(identical(other.exportStyle, exportStyle) || other.exportStyle == exportStyle));
}


@override
int get hashCode => Object.hash(runtimeType,writing,smartTyping,typewriter,paragraphFocus,compressImports,maxImageSide,imageQuality,exportStyle);

@override
String toString() {
  return 'WorkflowPreferences(writing: $writing, smartTyping: $smartTyping, typewriter: $typewriter, paragraphFocus: $paragraphFocus, compressImports: $compressImports, maxImageSide: $maxImageSide, imageQuality: $imageQuality, exportStyle: $exportStyle)';
}


}

/// @nodoc
abstract mixin class $WorkflowPreferencesCopyWith<$Res>  {
  factory $WorkflowPreferencesCopyWith(WorkflowPreferences value, $Res Function(WorkflowPreferences) _then) = _$WorkflowPreferencesCopyWithImpl;
@useResult
$Res call({
 bool writing, bool smartTyping, bool typewriter, bool paragraphFocus, bool compressImports, int maxImageSide, int imageQuality, ExportStyle exportStyle
});




}
/// @nodoc
class _$WorkflowPreferencesCopyWithImpl<$Res>
    implements $WorkflowPreferencesCopyWith<$Res> {
  _$WorkflowPreferencesCopyWithImpl(this._self, this._then);

  final WorkflowPreferences _self;
  final $Res Function(WorkflowPreferences) _then;

/// Create a copy of WorkflowPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? writing = null,Object? smartTyping = null,Object? typewriter = null,Object? paragraphFocus = null,Object? compressImports = null,Object? maxImageSide = null,Object? imageQuality = null,Object? exportStyle = null,}) {
  return _then(_self.copyWith(
writing: null == writing ? _self.writing : writing // ignore: cast_nullable_to_non_nullable
as bool,smartTyping: null == smartTyping ? _self.smartTyping : smartTyping // ignore: cast_nullable_to_non_nullable
as bool,typewriter: null == typewriter ? _self.typewriter : typewriter // ignore: cast_nullable_to_non_nullable
as bool,paragraphFocus: null == paragraphFocus ? _self.paragraphFocus : paragraphFocus // ignore: cast_nullable_to_non_nullable
as bool,compressImports: null == compressImports ? _self.compressImports : compressImports // ignore: cast_nullable_to_non_nullable
as bool,maxImageSide: null == maxImageSide ? _self.maxImageSide : maxImageSide // ignore: cast_nullable_to_non_nullable
as int,imageQuality: null == imageQuality ? _self.imageQuality : imageQuality // ignore: cast_nullable_to_non_nullable
as int,exportStyle: null == exportStyle ? _self.exportStyle : exportStyle // ignore: cast_nullable_to_non_nullable
as ExportStyle,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkflowPreferences].
extension WorkflowPreferencesPatterns on WorkflowPreferences {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkflowPreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkflowPreferences() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkflowPreferences value)  $default,){
final _that = this;
switch (_that) {
case _WorkflowPreferences():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkflowPreferences value)?  $default,){
final _that = this;
switch (_that) {
case _WorkflowPreferences() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool writing,  bool smartTyping,  bool typewriter,  bool paragraphFocus,  bool compressImports,  int maxImageSide,  int imageQuality,  ExportStyle exportStyle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkflowPreferences() when $default != null:
return $default(_that.writing,_that.smartTyping,_that.typewriter,_that.paragraphFocus,_that.compressImports,_that.maxImageSide,_that.imageQuality,_that.exportStyle);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool writing,  bool smartTyping,  bool typewriter,  bool paragraphFocus,  bool compressImports,  int maxImageSide,  int imageQuality,  ExportStyle exportStyle)  $default,) {final _that = this;
switch (_that) {
case _WorkflowPreferences():
return $default(_that.writing,_that.smartTyping,_that.typewriter,_that.paragraphFocus,_that.compressImports,_that.maxImageSide,_that.imageQuality,_that.exportStyle);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool writing,  bool smartTyping,  bool typewriter,  bool paragraphFocus,  bool compressImports,  int maxImageSide,  int imageQuality,  ExportStyle exportStyle)?  $default,) {final _that = this;
switch (_that) {
case _WorkflowPreferences() when $default != null:
return $default(_that.writing,_that.smartTyping,_that.typewriter,_that.paragraphFocus,_that.compressImports,_that.maxImageSide,_that.imageQuality,_that.exportStyle);case _:
  return null;

}
}

}

/// @nodoc


class _WorkflowPreferences implements WorkflowPreferences {
  const _WorkflowPreferences({this.writing = false, this.smartTyping = true, this.typewriter = false, this.paragraphFocus = false, this.compressImports = false, this.maxImageSide = 1920, this.imageQuality = 82, this.exportStyle = ExportStyle.standard});
  

@override@JsonKey() final  bool writing;
@override@JsonKey() final  bool smartTyping;
@override@JsonKey() final  bool typewriter;
@override@JsonKey() final  bool paragraphFocus;
@override@JsonKey() final  bool compressImports;
@override@JsonKey() final  int maxImageSide;
@override@JsonKey() final  int imageQuality;
@override@JsonKey() final  ExportStyle exportStyle;

/// Create a copy of WorkflowPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkflowPreferencesCopyWith<_WorkflowPreferences> get copyWith => __$WorkflowPreferencesCopyWithImpl<_WorkflowPreferences>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkflowPreferences&&(identical(other.writing, writing) || other.writing == writing)&&(identical(other.smartTyping, smartTyping) || other.smartTyping == smartTyping)&&(identical(other.typewriter, typewriter) || other.typewriter == typewriter)&&(identical(other.paragraphFocus, paragraphFocus) || other.paragraphFocus == paragraphFocus)&&(identical(other.compressImports, compressImports) || other.compressImports == compressImports)&&(identical(other.maxImageSide, maxImageSide) || other.maxImageSide == maxImageSide)&&(identical(other.imageQuality, imageQuality) || other.imageQuality == imageQuality)&&(identical(other.exportStyle, exportStyle) || other.exportStyle == exportStyle));
}


@override
int get hashCode => Object.hash(runtimeType,writing,smartTyping,typewriter,paragraphFocus,compressImports,maxImageSide,imageQuality,exportStyle);

@override
String toString() {
  return 'WorkflowPreferences(writing: $writing, smartTyping: $smartTyping, typewriter: $typewriter, paragraphFocus: $paragraphFocus, compressImports: $compressImports, maxImageSide: $maxImageSide, imageQuality: $imageQuality, exportStyle: $exportStyle)';
}


}

/// @nodoc
abstract mixin class _$WorkflowPreferencesCopyWith<$Res> implements $WorkflowPreferencesCopyWith<$Res> {
  factory _$WorkflowPreferencesCopyWith(_WorkflowPreferences value, $Res Function(_WorkflowPreferences) _then) = __$WorkflowPreferencesCopyWithImpl;
@override @useResult
$Res call({
 bool writing, bool smartTyping, bool typewriter, bool paragraphFocus, bool compressImports, int maxImageSide, int imageQuality, ExportStyle exportStyle
});




}
/// @nodoc
class __$WorkflowPreferencesCopyWithImpl<$Res>
    implements _$WorkflowPreferencesCopyWith<$Res> {
  __$WorkflowPreferencesCopyWithImpl(this._self, this._then);

  final _WorkflowPreferences _self;
  final $Res Function(_WorkflowPreferences) _then;

/// Create a copy of WorkflowPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? writing = null,Object? smartTyping = null,Object? typewriter = null,Object? paragraphFocus = null,Object? compressImports = null,Object? maxImageSide = null,Object? imageQuality = null,Object? exportStyle = null,}) {
  return _then(_WorkflowPreferences(
writing: null == writing ? _self.writing : writing // ignore: cast_nullable_to_non_nullable
as bool,smartTyping: null == smartTyping ? _self.smartTyping : smartTyping // ignore: cast_nullable_to_non_nullable
as bool,typewriter: null == typewriter ? _self.typewriter : typewriter // ignore: cast_nullable_to_non_nullable
as bool,paragraphFocus: null == paragraphFocus ? _self.paragraphFocus : paragraphFocus // ignore: cast_nullable_to_non_nullable
as bool,compressImports: null == compressImports ? _self.compressImports : compressImports // ignore: cast_nullable_to_non_nullable
as bool,maxImageSide: null == maxImageSide ? _self.maxImageSide : maxImageSide // ignore: cast_nullable_to_non_nullable
as int,imageQuality: null == imageQuality ? _self.imageQuality : imageQuality // ignore: cast_nullable_to_non_nullable
as int,exportStyle: null == exportStyle ? _self.exportStyle : exportStyle // ignore: cast_nullable_to_non_nullable
as ExportStyle,
  ));
}


}

// dart format on
