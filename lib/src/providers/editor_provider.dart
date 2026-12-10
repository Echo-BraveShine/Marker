import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'sample_markdown.dart';
export 'sample_markdown.dart';
part 'editor_provider.freezed.dart';

@freezed
abstract class EditorState with _$EditorState {
  const EditorState._();
  const factory EditorState({
    @Default(defaultMarkdown) String markdown,
    @Default(defaultMarkdown) String saved,
    String? path,
    @Default(true) bool restoring,
    @Default(false) bool busy,
    @Default(1) int cursorLine,
    @Default(1) int cursorColumn,
  }) = _EditorState;
  bool get dirty => markdown != saved;
}

final editorProvider = NotifierProvider<EditorNotifier, EditorState>(
  EditorNotifier.new,
);

class EditorNotifier extends Notifier<EditorState> {
  @override
  EditorState build() => const EditorState();
  void update(EditorState Function(EditorState) change) =>
      state = change(state);
  void setMarkdown(String text) => state = state.copyWith(markdown: text);
  void markSaved() => state = state.copyWith(saved: state.markdown);
}
