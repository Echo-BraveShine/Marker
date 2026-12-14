import 'editor_undo_controller.dart';
import 'package:flutter/services.dart';

/// Conservative single-key assistance. Paste, replacements and IME stay intact.
class MarkdownTypingFormatter extends TextInputFormatter {
  const MarkdownTypingFormatter();
  static const _handled = {10, 34, 40, 41, 91, 93, 96, 123, 125};
  static const _pairs = {'(': ')', '[': ']', '{': '}', '"': '"'};
  bool _insideFence(String source) {
    String? marker;
    for (final match in RegExp(
      r'^ {0,3}(`{3,}|~{3,})([^\n]*)',
      multiLine: true,
    ).allMatches(source)) {
      final current = match[1]!;
      if (marker == null) {
        marker = current;
      } else if (current[0] == marker[0] &&
          current.length >= marker.length &&
          match[2]!.trim().isEmpty) {
        marker = null;
      }
    }
    return marker != null;
  }

  static final _word = RegExp(r'[\p{L}\p{N}_]', unicode: true);
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (EditorUndoController.replaying ||
        !oldValue.selection.isValid ||
        !newValue.selection.isCollapsed ||
        !oldValue.composing.isCollapsed ||
        !newValue.composing.isCollapsed) {
      return newValue;
    }
    final start = oldValue.selection.start, end = oldValue.selection.end;
    final old = oldValue.text;
    if (end > old.length) return newValue;
    if (newValue.text.length != old.length - (end - start) + 1) return newValue;
    // Ordinary typing must not copy/compare the whole long document.
    if (start >= newValue.text.length ||
        !_handled.contains(newValue.text.codeUnitAt(start))) {
      return newValue;
    }
    if (!newValue.text.startsWith(old.substring(0, start)) ||
        !newValue.text.endsWith(old.substring(end))) {
      return newValue;
    }
    final typed = newValue.text.substring(start, start + 1);
    TextEditingValue result(String text, int caret) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: caret),
    );
    if (start != end) {
      final close = _pairs[typed] ?? (typed == '`' ? '`' : null);
      if (close == null) return newValue;
      return TextEditingValue(
        text:
            '${old.substring(0, start)}$typed${old.substring(start, end)}$close${old.substring(end)}',
        selection: TextSelection(baseOffset: start + 1, extentOffset: end + 1),
      );
    }
    if (typed == '\n') {
      final lineStart = start == 0 ? 0 : old.lastIndexOf('\n', start - 1) + 1;
      final before = old.substring(lineStart, start);
      final list = RegExp(
        r'^([ \t]*)([-+*]|\d+[.)])([ \t]+)(?:\[([ xX])\]([ \t]+))?(.*)$',
      ).firstMatch(before);
      final insideFence = _insideFence(old.substring(0, lineStart));
      if (list != null && !insideFence) {
        final rest = old.substring(start).split('\n').first;
        if (list[6]!.trim().isEmpty && rest.trim().isEmpty) {
          return result(old.replaceRange(lineStart, start, ''), lineStart);
        }
        var marker = list[2]!;
        if (RegExp(r'^\d').hasMatch(marker)) {
          marker =
              '${int.parse(marker.substring(0, marker.length - 1)) + 1}${marker.substring(marker.length - 1)}';
        }
        final prefix =
            '${list[1]}$marker${list[3]}${list[4] == null ? '' : '[ ]${list[5]}'}';
        return result(
          '${newValue.text.substring(0, start + 1)}$prefix${newValue.text.substring(start + 1)}',
          start + 1 + prefix.length,
        );
      }
      final fence = RegExp(
        r'^([ \t]*)(`{3,}|~{3,})[A-Za-z0-9_-]+\s*$',
      ).firstMatch(before);
      if (fence != null &&
          !insideFence &&
          old.substring(start).trim().isEmpty &&
          RegExp(
            r'^\s*(?:`{3,}|~{3,})',
            multiLine: true,
          ).allMatches(old.substring(0, lineStart)).length.isEven) {
        final indent = fence[1]!;
        return result(
          '${newValue.text.substring(0, start + 1)}$indent\n$indent${fence[2]}${newValue.text.substring(start + 1)}',
          start + 1 + indent.length,
        );
      }
      final indent = RegExp(r'^[ \t]+').stringMatch(before) ?? '';
      if (indent.isNotEmpty) {
        return result(
          '${newValue.text.substring(0, start + 1)}$indent${newValue.text.substring(start + 1)}',
          start + 1 + indent.length,
        );
      }
      return newValue;
    }
    if (_pairs.values.contains(typed) &&
        start < old.length &&
        old[start] == typed) {
      return result(old, start + 1);
    }
    final close = _pairs[typed];
    if (close == null) return newValue;
    final next = start < old.length ? old.substring(start, start + 1) : '';
    if (next.isNotEmpty && _word.hasMatch(next)) return newValue;
    if (typed == '"' &&
        start > 0 &&
        _word.hasMatch(old.substring(start - 1, start))) {
      return newValue;
    }
    return result(
      '${newValue.text.substring(0, start + 1)}$close${newValue.text.substring(start + 1)}',
      start + 1,
    );
  }
}

/// Pasting a web URL over a single-line selection creates a Markdown link.
TextEditingValue markdownPasteValue(
  TextEditingValue value,
  String pasted, {
  bool smart = true,
}) {
  final selection = value.selection;
  final start = selection.isValid
      ? selection.start.clamp(0, value.text.length)
      : value.text.length;
  final end = selection.isValid
      ? selection.end.clamp(start, value.text.length)
      : start;
  var insertion = pasted;
  final uri = Uri.tryParse(pasted);
  if (smart &&
      start < end &&
      !value.text.substring(start, end).contains('\n') &&
      !RegExp(r'\s').hasMatch(pasted) &&
      uri != null &&
      ['http', 'https'].contains(uri.scheme) &&
      uri.host.isNotEmpty) {
    final label = value.text
        .substring(start, end)
        .replaceAll(r'\', r'\\')
        .replaceAll('[', r'\[')
        .replaceAll(']', r'\]');
    insertion = '[$label](<${uri.toString()}>)';
  }
  return TextEditingValue(
    text: value.text.replaceRange(start, end, insertion),
    selection: TextSelection.collapsed(offset: start + insertion.length),
  );
}
