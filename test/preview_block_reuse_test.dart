import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';
import 'package:marker/src/widgets/marker_markdown_style.dart';

void main() {
  testWidgets(
    'unchanged blocks reuse widgets, links stay live and theme invalidates cache',
    (tester) async {
      final anchors = MarkdownScrollAnchors();
      final scroll = ScrollController();
      var links = 0;
      Widget page(String tail, {bool dark = false}) {
        final source =
            '# Heading\n\nUnchanged **paragraph**.\n\n[Open](https://example.com)\n\n$tail';
        final nodes = md.Document().parseLines(source.split('\n'));
        return MaterialApp(
          theme: dark ? MarkerAppTheme().dark() : MarkerAppTheme().light(),
          home: Builder(
            builder: (context) => AnchoredMarkdown(
              data: source,
              anchors: anchors,
              sourceLines: markdownBlockLines(source, nodes),
              controller: scroll,
              reuseIdentity: ('document', dark),
              styleSheet: MarkerMarkdownStyle.build(context),
              onTapLink: (_, _, _) => links++,
            ),
          ),
        );
      }

      await tester.pumpWidget(page('First ending'));
      await tester.pumpAndSettle();
      final first = tester
          .widget<KeyedSubtree>(find.byKey(anchors.keys[1]))
          .child;
      await tester.pumpWidget(page('Edited ending'));
      await tester.pumpAndSettle();
      expect(
        identical(
          first,
          tester.widget<KeyedSubtree>(find.byKey(anchors.keys[1])).child,
        ),
        isTrue,
      );
      await tester.tap(find.text('Open'));
      expect(links, 1);
      await tester.pumpWidget(page('Edited ending', dark: true));
      await tester.pumpAndSettle();
      expect(
        identical(
          first,
          tester.widget<KeyedSubtree>(find.byKey(anchors.keys[1])).child,
        ),
        isFalse,
      );
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
    },
  );
}
