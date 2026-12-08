part of '../../main.dart';

extension _HomeEditing on _MarkerHomeState {
  void _configureSearchHighlights(EditorState editorState) {
    _controller.searchQuery = editorState.searchVisible
        ? editorState.searchQuery
        : '';
    _controller.searchCaseSensitive = editorState.searchCaseSensitive;
    _controller.searchWholeWord = editorState.searchWholeWord;
    _controller.resolvedSearchMatches =
        editorState.searchVisible && editorState.searchRegex
        ? [
            for (final hit
                in ref
                        .watch(
                          editorSearchResultsProvider((
                            text: _controller.text,
                            query: editorState.searchQuery,
                            caseSensitive: editorState.searchCaseSensitive,
                            regex: true,
                            wholeWord: editorState.searchWholeWord,
                          )),
                        )
                        .asData
                        ?.value ??
                    <EditorSearchHit>[])
              TextRange(start: hit.start, end: hit.end),
          ]
        : null;
  }

  void _changed() {
    if (!mounted || _switchingDocument) return;
    _scheduleDocumentSession();
    final previous = ref.read(editorProvider);
    final text = _controller.text;
    final textChanged = previous.markdown != text;
    if (_mode != 0) {
      ref
          .read(previewRenderProvider.notifier)
          .request(
            text,
            composing:
                _controller.value.composing.isValid &&
                !_controller.value.composing.isCollapsed,
          );
    }
    _centerWritingCaret();
    final offset = _controller.selection.isValid
        ? _controller.selection.extentOffset
        : 0;
    _lineIndex.update(text);
    final lineIndex = _lineIndex.lineAt(offset);
    final line = lineIndex + 1;
    final column = offset - _lineIndex.start(lineIndex) + 1;
    if (textChanged ||
        previous.cursorLine != line ||
        previous.cursorColumn != column) {
      ref
          .read(editorProvider.notifier)
          .update(
            (state) => state.copyWith(
              markdown: text,
              cursorLine: line,
              cursorColumn: column,
            ),
          );
    }
    if (_restoring || _lastDraftText == text) return;
    _lastDraftText = text;
    _snapshot();
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 350), () async {
      try {
        await _persist();
      } catch (e) {
        _error(e);
      }
    });
    if (desktopWindow) {
      final title = '$_name${_dirty ? ' •' : ''}';
      if (_lastWindowTitle != title) {
        _lastWindowTitle = title;
        windowManager.setTitle(title);
      }
    }
  }
}
