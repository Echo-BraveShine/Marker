import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Smart typing must never transform values being replayed from undo history.
class EditorUndoController extends UndoHistoryController
    with UndoManagerClient {
  static int _replayDepth = 0;
  static bool get replaying => _replayDepth > 0;
  void _replay(VoidCallback operation) {
    _replayDepth++;
    try {
      operation();
    } finally {
      _replayDepth--;
    }
  }

  FocusNode? _focus;
  bool Function()? _canEdit;
  bool _disposed = false;

  void bind(FocusNode focus, {bool Function()? canEdit}) {
    assert(_focus == null);
    _focus = focus;
    _canEdit = canEdit;
    focus.addListener(_focusChanged);
    addListener(_publishNativeState);
    FocusManager.instance.addEarlyKeyEventHandler(_handleKey);
    _focusChanged();
  }

  @override
  bool get canUndo => value.canUndo;
  @override
  bool get canRedo => value.canRedo;

  @override
  void undo() {
    if (_disposed || _canEdit?.call() == false) return;
    _replay(super.undo);
  }

  @override
  void redo() {
    if (_disposed || _canEdit?.call() == false) return;
    _replay(super.redo);
  }

  KeyEventResult _handleKey(KeyEvent event) {
    if (_focus?.hasFocus != true ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (keyboard.isAltPressed ||
        (apple
            ? !keyboard.isMetaPressed || keyboard.isControlPressed
            : !keyboard.isControlPressed || keyboard.isMetaPressed)) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyZ) {
      keyboard.isShiftPressed ? redo() : undo();
    } else if (!apple &&
        event.logicalKey == LogicalKeyboardKey.keyY &&
        !keyboard.isShiftPressed) {
      redo();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _focusChanged() {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    // EditableText installs its client during the same focus notification.
    // Register afterward, only while this editor still owns focus.
    scheduleMicrotask(() {
      if (_disposed) return;
      if (_focus?.hasFocus == true) {
        UndoManager.client = this;
        _publishNativeState();
      } else if (identical(UndoManager.client, this)) {
        UndoManager.client = null;
      }
    });
  }

  void _publishNativeState() {
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        identical(UndoManager.client, this)) {
      UndoManager.setUndoState(canUndo: canUndo, canRedo: canRedo);
    }
  }

  @override
  void handlePlatformUndo(UndoDirection direction) {
    direction == UndoDirection.undo ? undo() : redo();
  }

  @override
  void dispose() {
    _disposed = true;
    _focus?.removeListener(_focusChanged);
    FocusManager.instance.removeEarlyKeyEventHandler(_handleKey);
    if (identical(UndoManager.client, this)) UndoManager.client = null;
    super.dispose();
  }
}
