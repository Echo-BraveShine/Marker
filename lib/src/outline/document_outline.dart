import '../providers/sidebar_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown/markdown.dart' as md;
import '../providers/editor_provider.dart';

class OutlineHeading {
  const OutlineHeading(this.title, this.level, this.line, this.offset);
  final String title;
  final int level, line, offset;
}

/// Record source positions inside Markdown's own heading parsers, including
/// multiline Setext headings. Fences, HTML and indented code retain normal rules.
List<OutlineHeading> documentOutline(String source) {
  final starts = <int>[0];
  for (var i = 0; i < source.length; i++) {
    if (source.codeUnitAt(i) == 10) starts.add(i + 1);
  }
  final positions = <md.Node, int>{};
  final document = md.Document(
    encodeHtml: false,
    extensionSet: md.ExtensionSet.gitHubFlavored,
    blockSyntaxes: [_LocatedHeader(positions), _LocatedSetext(positions)],
  );
  final nodes = document.parseLines(source.split('\n'));
  return [
    for (final node in nodes.whereType<md.Element>())
      if (positions.containsKey(node))
        OutlineHeading(
          node.textContent,
          int.parse(node.tag[1]),
          positions[node]!,
          starts[positions[node]!],
        ),
  ];
}

class _LocatedHeader extends md.HeaderSyntax {
  _LocatedHeader(this.positions);
  final Map<md.Node, int> positions;
  @override
  md.Node parse(md.BlockParser parser) {
    final line = parser.lines.indexOf(parser.current);
    final node = super.parse(parser);
    positions[node] = line;
    return node;
  }
}

class _LocatedSetext extends md.SetextHeaderSyntax {
  _LocatedSetext(this.positions);
  final Map<md.Node, int> positions;
  @override
  md.Node? parse(md.BlockParser parser) {
    final line = parser.lines.indexOf(parser.linesToConsume.first);
    final node = super.parse(parser);
    if (node != null) positions[node] = line;
    return node;
  }
}

final documentOutlineProvider = Provider<List<OutlineHeading>>(
  (ref) => documentOutline(ref.watch(editorProvider.select((s) => s.markdown))),
);
final outlineVisibleProvider = NotifierProvider<OutlineVisibility, bool>(
  OutlineVisibility.new,
);

class OutlineVisibility extends Notifier<bool> {
  @override
  bool build() => ref.watch(sidebarSectionProvider) == SidebarSection.outline;
  void set(bool visible) {
    if (visible) {
      ref.read(sidebarSectionProvider.notifier).select(SidebarSection.outline);
    } else if (ref.read(sidebarSectionProvider) == SidebarSection.outline) {
      ref.read(sidebarSectionProvider.notifier).select(SidebarSection.files);
    }
  }
}

/// null follows the caret; a value follows the pane most recently scrolled.
final outlineViewportOffsetProvider =
    NotifierProvider<OutlineViewportOffset, int?>(OutlineViewportOffset.new);

class OutlineViewportOffset extends Notifier<int?> {
  @override
  int? build() => null;
  void set(int? offset) {
    if (state != offset) state = offset;
  }
}
