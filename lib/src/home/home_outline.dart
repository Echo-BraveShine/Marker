part of '../../main.dart';

extension _HomeOutline on _MarkerHomeState {
  void _trackOutline(bool fromPreview) {
    if (!mounted || _linkedScroll.synchronizing) return;
    _outlineFromPreview = fromPreview;
    if (_outlineNavigating || !_sidebar || !ref.read(outlineVisibleProvider)) {
      return;
    }
    if (_outlineTrackingScheduled) return;
    _outlineTrackingScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _outlineTrackingScheduled = false;
      if (!mounted || _outlineNavigating || !ref.read(outlineVisibleProvider)) {
        return;
      }
      int? offset;
      if (_outlineFromPreview && _previewScroll.hasClients) {
        final position = _previewAnchors
            .positions(_previewScroll)
            .where((p) => p.offset <= _previewScroll.offset + 8)
            .lastOrNull;
        if (position != null) {
          _lineIndex.update(_controller.text);
          offset = _lineIndex.start(
            position.line.clamp(0, _lineIndex.length - 1),
          );
        }
      } else {
        final editor = _editable();
        if (editor != null && editor.hasSize) {
          offset = editor
              .getPositionForPoint(editor.localToGlobal(const Offset(0, 8)))
              .offset;
        }
      }
      if (offset != null) {
        ref.read(outlineViewportOffsetProvider.notifier).set(offset);
      }
    });
  }

  void _selectHeading(OutlineHeading heading) {
    if (_busy) return;
    _previewRender.request(_controller.text, immediate: true);
    final serial = ++_outlineNavigationSerial;
    _outlineNavigating = true;
    ref.read(outlineViewportOffsetProvider.notifier).set(null);
    _focus.unfocus();
    _linkedScroll.takeEditorControl();
    _controller.selection = TextSelection.collapsed(offset: heading.offset);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || serial != _outlineNavigationSerial) return;
      try {
        if (_mode != 2) {
          _focus.context
              ?.findAncestorStateOfType<EditableTextState>()
              ?.bringIntoView(TextPosition(offset: heading.offset));
        }
        if (_mode == 2 && _previewScroll.hasClients) {
          final block = _previewAnchors
              .positions(_previewScroll)
              .where((p) => p.line <= heading.line)
              .lastOrNull;
          if (block != null) {
            await _previewScroll.animateTo(
              block.offset.clamp(0, _previewScroll.position.maxScrollExtent),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
            );
          }
        }
      } finally {
        if (serial == _outlineNavigationSerial) _outlineNavigating = false;
      }
    });
  }
}
