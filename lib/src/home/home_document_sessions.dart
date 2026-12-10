part of '../../main.dart';

extension _HomeDocumentSessions on _MarkerHomeState {
  void _scheduleDocumentSession() {
    if (!mounted ||
        _restoring ||
        _switchingDocument ||
        _restoringDocumentSession ||
        _linkedScroll.synchronizing) {
      return;
    }
    _sessionTimer?.cancel();
    _sessionTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _captureDocumentSession();
      unawaited(_documentSessions.save().catchError((Object _) {}));
    });
  }

  void _captureDocumentSession() {
    final id = _loadedDocumentId;
    if (id == null ||
        !mounted ||
        _restoringDocumentSession ||
        !ref.read(workspaceProvider).documents.any((doc) => doc.id == id)) {
      return;
    }
    final old =
        ref.read(documentSessionsProvider)[id] ?? const DocumentSession();
    final selection = _controller.selection;
    var session = old.copyWith(
      base: selection.isValid ? selection.baseOffset : 0,
      extent: selection.isValid ? selection.extentOffset : 0,
      mode: ref.read(editorLayoutProvider).mode,
      ratio: _ratio,
    );
    final field = _editable();
    if (_mode != 2 && field != null && field.hasSize) {
      final top = field.getPositionForPoint(field.localToGlobal(Offset.zero));
      final caret = field.getLocalRectForCaret(top);
      session = session.copyWith(
        editorAnchor: top.offset,
        editorInset: caret.top / field.preferredLineHeight,
      );
    }
    if (_mode != 0 && _previewScroll.hasClients) {
      final blocks = _previewAnchors.positions(_previewScroll);
      final block =
          blocks.where((b) => b.offset <= _previewScroll.offset).lastOrNull ??
          blocks.firstOrNull;
      if (block != null) {
        session = session.copyWith(
          previewLine: block.line,
          previewInset: (_previewScroll.offset - block.offset).clamp(
            0,
            double.infinity,
          ),
        );
      }
    }
    _documentSessions.remember(id, session);
    final path = ref
        .read(workspaceProvider)
        .documents
        .where((d) => d.id == id)
        .firstOrNull
        ?.path;
    if (path != null) {
      _documentSessions.rememberPath(
        DocumentSessions.pathKey(path, mobileRoot: _sessionMobileRoot),
        session,
      );
    }
  }

  void _loadActive() {
    _captureDocumentSession();
    _sessionTimer?.cancel();
    final serial = ++_sessionRestoreSerial;
    _previewLayoutSerial++;
    _linkedScroll.reset();
    _lastWindowTitle = null;
    _draftTimer?.cancel();
    final document = _workspace.active;
    final sessions = ref.read(documentSessionsProvider);
    final session =
        sessions[document?.id] ??
        (document?.path == null
            ? null
            : sessions[DocumentSessions.pathKey(
                document!.path!,
                mobileRoot: _sessionMobileRoot,
              )]);
    _loadedDocumentId = document?.id;
    _switchingDocument = true;
    _restoringDocumentSession = true;
    final text = document?.text ?? '';
    final selection = TextSelection(
      baseOffset: (session?.base ?? 0).clamp(0, text.length),
      extentOffset: (session?.extent ?? 0).clamp(0, text.length),
    );
    try {
      _controller.value = TextEditingValue(text: text, selection: selection);
      _lineIndex.update(text);
      final line = _lineIndex.lineAt(selection.extentOffset);
      ref
          .read(editorProvider.notifier)
          .update(
            (s) => s.copyWith(
              path: document?.path,
              markdown: text,
              saved: document?.saved ?? '',
              cursorLine: line + 1,
              cursorColumn: selection.extentOffset - _lineIndex.start(line) + 1,
            ),
          );
      ref
          .read(editorLayoutProvider.notifier)
          .restoreDocumentView(mode: session?.mode, ratio: session?.ratio);
      _lastDraftText = text;
      _previewRender.request(text, immediate: true);
    } finally {
      _switchingDocument = false;
    }
    void restore(int remaining) {
      if (!mounted || serial != _sessionRestoreSerial) return;
      if (_controller.text != text || document?.id != _workspace.active?.id) {
        _restoringDocumentSession = false;
        return;
      }
      _linkedScroll.beginContentUpdate();
      _linkedScroll.finishContentUpdate(() {
        final field = _editable();
        if (_mode != 2 &&
            field != null &&
            field.hasSize &&
            _editorScroll.hasClients) {
          final caret = field.getLocalRectForCaret(
            TextPosition(
              offset: (session?.editorAnchor ?? 0).clamp(0, text.length),
            ),
          );
          final target =
              caret.top +
              _editorScroll.offset -
              (session?.editorInset ?? 0) * field.preferredLineHeight;
          _editorScroll.jumpTo(
            target.clamp(0, _editorScroll.position.maxScrollExtent),
          );
        }
        if (_mode != 0 && _previewScroll.hasClients) {
          final positions = _previewAnchors.positions(_previewScroll);
          final block = positions
              .where((b) => b.line <= (session?.previewLine ?? 0))
              .lastOrNull;
          final target = (block?.offset ?? 0) + (session?.previewInset ?? 0);
          _previewScroll.jumpTo(
            target.clamp(0, _previewScroll.position.maxScrollExtent),
          );
        }
      });
      if (remaining > 0) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => restore(remaining - 1),
        );
        WidgetsBinding.instance.scheduleFrame();
      } else {
        _restoringDocumentSession = false;
        _trackOutline(_mode == 2);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => restore(1));
    _revealSelectedDocument();
    if (desktopWindow) windowManager.setTitle(_name);
  }
}
