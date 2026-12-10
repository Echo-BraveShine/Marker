import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
part 'editor_layout_provider.freezed.dart';

@freezed
abstract class EditorLayoutState with _$EditorLayoutState {
  const factory EditorLayoutState({
    @Default(14) double fontSize,
    @Default(false) bool serif,
    @Default(1) int mode,
    @Default(false) bool toolbarExpanded,
    @Default(.5) double ratio,
  }) = _EditorLayoutState;
}

final editorLayoutProvider =
    NotifierProvider<EditorLayoutController, EditorLayoutState>(
      EditorLayoutController.new,
    );

/// Live display settings only. DocumentSessions persists per-document mode/ratio;
/// fonts and syntax-panel visibility keep their existing application-session life.
class EditorLayoutController extends Notifier<EditorLayoutState> {
  @override
  EditorLayoutState build() => const EditorLayoutState();
  void update(EditorLayoutState Function(EditorLayoutState) change) =>
      state = change(state);
  void restoreDocumentView({int? mode, double? ratio}) => state = state
      .copyWith(mode: mode ?? state.mode, ratio: ratio ?? state.ratio);
}
