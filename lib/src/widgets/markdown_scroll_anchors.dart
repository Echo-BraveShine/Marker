import 'dart:collection';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;

/// Match parsed top-level blocks to monotonically increasing source lines.
/// Parsing remains entirely owned by Markdown, including references and Setext.
List<int> markdownBlockLines(String source, List<md.Node> nodes) {
  final lines = source.split('\n');
  String normalize(String value) =>
      value.replaceAll(RegExp(r'[\s#>*_`~\[\]!|\\]'), '');
  String firstText(md.Node node) {
    if (node is md.Text && node.text.trim().isNotEmpty) {
      return node.text.split('\n').first;
    }
    if (node is md.Element) {
      if (node.tag == 'img') return node.attributes['alt'] ?? '';
      for (final child in node.children ?? <md.Node>[]) {
        final text = firstText(child);
        if (text.isNotEmpty) return text;
      }
    }
    return '';
  }

  final normalized = <int, String>{};
  final result = <int>[];
  var cursor = 0;
  for (final node in nodes) {
    var needle = normalize(firstText(node));
    if (needle.length > 30) needle = needle.substring(0, 30);
    var found = -1;
    for (var i = cursor; i < lines.length; i++) {
      if (needle.isNotEmpty &&
          (normalized[i] ??= normalize(lines[i])).contains(needle)) {
        found = i;
        break;
      }
      if (needle.isEmpty && lines[i].trim().isNotEmpty) {
        found = i;
        break;
      }
    }
    if (found < 0) found = cursor.clamp(0, lines.length - 1);
    var start = found;
    if (node is md.Element &&
        (node.tag == 'pre' ||
            node.tag == 'mermaid' ||
            node.tag == 'math-block')) {
      if (found > cursor &&
          RegExp(r'^\s*(```|~~~|\$\$)').hasMatch(lines[found - 1])) {
        start--;
      }
    }
    result.add(start);
    cursor = found + 1;
  }
  return result;
}

class MarkdownScrollAnchors {
  final keys = <GlobalKey>[];
  final _contentKey = GlobalKey();
  Size? _measuredSize;
  List<({int line, double offset})>? _cachedPositions;
  List<int> lines = [];
  List<String> _blocks = [];
  String? _preparedSource;
  final _rendered = <GlobalKey, ({String source, Widget child})>{};
  static final _interactiveSyntax = RegExp(r'\[|<|://|@|www\.');
  Object? _renderIdentity;
  void configureReuse(Object? identity) {
    if (identity == null || identity != _renderIdentity) _rendered.clear();
    _renderIdentity = identity;
  }

  Widget reuseBlock(int index, Widget child) {
    final source = _blocks[index];
    // Markdown disposes old link recognizers on parse; never reuse those spans.
    if (_renderIdentity == null || source.contains(_interactiveSyntax)) {
      _rendered.remove(keys[index]);
      return child;
    }
    final key = keys[index];
    final old = _rendered[key];
    if (old?.source == source) return old!.child;
    _rendered[key] = (source: source, child: child);
    return child;
  }

  void prepare(List<int> starts, String source) {
    if (source == _preparedSource && listEquals(starts, lines)) return;
    _preparedSource = source;
    final sourceLines = source.split('\n');
    final blocks = [
      for (var i = 0; i < starts.length; i++)
        sourceLines
            .sublist(
              starts[i].clamp(0, sourceLines.length),
              (i + 1 < starts.length ? starts[i + 1] : sourceLines.length)
                  .clamp(starts[i], sourceLines.length),
            )
            .join('\n'),
    ];
    final available = <String, Queue<GlobalKey>>{};
    for (var i = 0; i < _blocks.length; i++) {
      (available[_blocks[i]] ??= Queue<GlobalKey>()).add(keys[i]);
    }
    final next = <GlobalKey?>[
      for (final block in blocks)
        available[block]?.isNotEmpty == true
            ? available[block]!.removeFirst()
            : null,
    ];
    final used = next.whereType<GlobalKey>().toSet();
    for (var i = 0; i < next.length; i++) {
      if (next[i] == null) {
        final candidate = i < keys.length && !used.contains(keys[i])
            ? keys[i]
            : GlobalKey();
        next[i] = candidate;
        used.add(candidate);
      }
    }
    keys
      ..clear()
      ..addAll(next.cast<GlobalKey>());
    _rendered.removeWhere((key, _) => !used.contains(key));
    _blocks = blocks;
    lines = List.of(starts);
    _cachedPositions = null;
  }

  ({GlobalKey key, double inset})? captureViewport(
    ScrollController controller,
  ) {
    final offsets = positions(controller);
    if (offsets.isEmpty) return null;
    var index = 0;
    for (var i = 0; i < offsets.length; i++) {
      if (offsets[i].offset > controller.offset) break;
      index = i;
    }
    final lineIndex = lines.indexOf(offsets[index].line);
    if (lineIndex < 0) return null;
    return (
      key: keys[lineIndex],
      inset: controller.offset - offsets[index].offset,
    );
  }

  void restoreViewport(
    ScrollController controller,
    ({GlobalKey key, double inset}) bookmark,
  ) {
    if (!controller.hasClients || !controller.position.hasContentDimensions) {
      return;
    }
    final render = bookmark.key.currentContext?.findRenderObject();
    if (render == null || !render.attached) return;
    final viewport = RenderAbstractViewport.maybeOf(render);
    if (viewport == null) return;
    final target =
        (viewport.getOffsetToReveal(render, 0).offset + bookmark.inset)
            .clamp(
              controller.position.minScrollExtent,
              controller.position.maxScrollExtent,
            )
            .toDouble();
    if ((controller.offset - target).abs() > .5) controller.jumpTo(target);
  }

  List<({int line, double offset})> positions(ScrollController controller) {
    if (!controller.hasClients) return [];
    final content =
        _contentKey.currentContext?.findRenderObject() as RenderBox?;
    final size = content?.hasSize == true ? content!.size : null;
    if (size != null && size == _measuredSize && _cachedPositions != null) {
      return _cachedPositions!;
    }
    final result = <({int line, double offset})>[];
    for (var i = 0; i < lines.length; i++) {
      final render = keys[i].currentContext?.findRenderObject();
      if (render == null || !render.attached) continue;
      final viewport = RenderAbstractViewport.maybeOf(render);
      if (viewport == null) continue;
      result.add((
        line: lines[i],
        offset: viewport.getOffsetToReveal(render, 0).offset,
      ));
    }
    _measuredSize = size;
    _cachedPositions = result;
    return result;
  }
}

class AnchoredMarkdown extends Markdown {
  const AnchoredMarkdown({
    super.key,
    required super.data,
    required this.sourceLines,
    required this.anchors,
    this.reuseIdentity,
    super.controller,
    super.extensionSet,
    super.blockSyntaxes,
    super.inlineSyntaxes,
    super.builders,
    super.onTapLink,
    super.sizedImageBuilder,
    super.selectable,
    super.padding,
    super.styleSheet,
  });
  final Object? reuseIdentity;
  final List<int> sourceLines;
  final MarkdownScrollAnchors anchors;
  @override
  Widget build(BuildContext context, List<Widget>? children) {
    anchors.configureReuse(
      reuseIdentity == null ? null : (reuseIdentity, styleSheet),
    );
    anchors.prepare(sourceLines, data);
    // Markdown inserts one spacing widget between top-level blocks.
    return SingleChildScrollView(
      controller: controller,
      padding: padding,
      child: Column(
        key: anchors._contentKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children!.length; i++)
            if (i.isEven && i ~/ 2 < anchors.lines.length)
              KeyedSubtree(
                key: anchors.keys[i ~/ 2],
                child: anchors.reuseBlock(i ~/ 2, children[i]),
              )
            else
              children[i],
        ],
      ),
    );
  }
}

/// Piecewise interpolation aligns corresponding source blocks, not total lengths.
double interpolateScroll(
  double value,
  List<({double source, double target})> anchors,
) {
  if (anchors.isEmpty) return value;
  if (value <= anchors.first.source) return anchors.first.target;
  if (value >= anchors.last.source) return anchors.last.target;
  var low = 1, high = anchors.length - 1;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (value <= anchors[middle].source) {
      high = middle;
    } else {
      low = middle + 1;
    }
  }
  final a = anchors[low - 1], b = anchors[low];
  final span = b.source - a.source;
  return span <= 0
      ? b.target
      : a.target + (b.target - a.target) * (value - a.source) / span;
}
