import 'markdown_scroll_anchors.dart' show interpolateScroll;

/// Rebuild only when document geometry changes, never for each wheel/touch tick.
class MarkdownScrollMap {
  Object? _signature;
  List<({double source, double target})> _forward = [], _reverse = [];

  double map({
    required bool fromEditor,
    required double offset,
    required List<({int line, double offset})> preview,
    required List<double> editor,
    required double editorExtent,
    required double previewExtent,
  }) {
    final signature = (preview, editor, editorExtent, previewExtent);
    if (signature != _signature) {
      _signature = signature;
      _forward = _points(preview, editor, editorExtent, previewExtent, true);
      _reverse = _points(preview, editor, previewExtent, editorExtent, false);
    }
    return interpolateScroll(offset, fromEditor ? _forward : _reverse);
  }

  List<({double source, double target})> _points(
    List<({int line, double offset})> preview,
    List<double> editor,
    double sourceExtent,
    double targetExtent,
    bool forward,
  ) {
    final points = <({double source, double target})>[(source: 0, target: 0)];
    for (var i = 0; i < preview.length && i < editor.length; i++) {
      final a = forward ? editor[i] : preview[i].offset;
      final b = forward ? preview[i].offset : editor[i];
      if (a > points.last.source &&
          b >= points.last.target &&
          a < sourceExtent &&
          b < targetExtent) {
        points.add((source: a, target: b));
      }
    }
    points.add((source: sourceExtent, target: targetExtent));
    return points;
  }
}
