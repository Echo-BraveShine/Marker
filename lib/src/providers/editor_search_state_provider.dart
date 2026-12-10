import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
part 'editor_search_state_provider.freezed.dart';

@freezed
abstract class EditorSearchState with _$EditorSearchState {
  const factory EditorSearchState({
    @Default(false) bool searchVisible,
    @Default(false) bool replaceVisible,
    @Default('') String searchQuery,
    @Default('') String replacement,
    @Default(false) bool searchCaseSensitive,
    @Default(false) bool searchRegex,
    @Default(false) bool searchWholeWord,
  }) = _EditorSearchState;
}

final editorSearchStateProvider =
    NotifierProvider<EditorSearchController, EditorSearchState>(
      EditorSearchController.new,
    );

class EditorSearchController extends Notifier<EditorSearchState> {
  @override
  EditorSearchState build() => const EditorSearchState();
  void update(EditorSearchState Function(EditorSearchState) change) =>
      state = change(state);
  void open({bool replace = false}) =>
      state = state.copyWith(searchVisible: true, replaceVisible: replace);
  void close() => state = state.copyWith(searchVisible: false);
}

/// Replacement input stays local to the search bar; only highlight changes
/// invalidate the editor's highlight configuration.
typedef EditorSearchHighlightView = ({
  bool searchVisible,
  String searchQuery,
  bool searchCaseSensitive,
  bool searchRegex,
  bool searchWholeWord,
});
final editorSearchHighlightsProvider = Provider<EditorSearchHighlightView>(
  (ref) => ref.watch(
    editorSearchStateProvider.select(
      (s) => (
        searchVisible: s.searchVisible,
        searchQuery: s.searchQuery,
        searchCaseSensitive: s.searchCaseSensitive,
        searchRegex: s.searchRegex,
        searchWholeWord: s.searchWholeWord,
      ),
    ),
  ),
);
