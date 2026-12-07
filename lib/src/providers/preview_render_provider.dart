import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'editor_provider.dart';

/// Derived preview snapshot; editing and autosave always use the live document.
final previewRenderProvider = NotifierProvider<PreviewRenderController, String>(
  PreviewRenderController.new,
);

class PreviewRenderController extends Notifier<String> {
  Timer? _timer;
  String? _pending;
  bool _composing = false;
  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return ref.read(editorProvider).markdown;
  }

  void cancelPending() {
    _timer?.cancel();
    _timer = null;
    _pending = null;
  }

  void request(String text, {bool composing = false, bool immediate = false}) {
    if (!immediate && _pending == text && _composing == composing) return;
    _pending = text;
    _composing = composing;
    _timer?.cancel();
    _timer = null;
    if (immediate) {
      state = text;
      return;
    }
    if (composing || state == text) return;
    final delay = text.length > 60000 ? 240 : 120;
    _timer = Timer(Duration(milliseconds: delay), () {
      _timer = null;
      state = text;
    });
  }
}
