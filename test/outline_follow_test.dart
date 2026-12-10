import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/outline/document_outline.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';

void main() {
  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.iOS,
    TargetPlatform.android,
  ]) {
    testWidgets('outline follows editor and preview viewport on $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      mobileWindow = [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ].contains(platform);
      await tester.binding.setSurfaceSize(
        mobileWindow ? const Size(850, 390) : const Size(1100, 700),
      );
      final text = List.generate(
        100,
        (i) => '# Section $i\n\nParagraph $i.\n\n',
      ).join();
      SharedPreferences.setMockInitialValues({
        'localeTag': 'en',
        'workspaceV1': jsonEncode({
          'documents': [
            {'id': 'follow', 'text': text, 'saved': text, 'lastEdited': 0},
          ],
          'activeId': 'follow',
        }),
      });
      final container = ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      await tester.runAsync(
        () => container.read(themeProvider.notifier).init(),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Document outline'));
      await tester.pumpAndSettle();
      final editor = tester.widget<CupertinoTextField>(
        find.byKey(const Key('editor')),
      );
      final editable = tester
          .state<EditableTextState>(
            find.descendant(
              of: find.byKey(const Key('editor')),
              matching: find.byType(EditableText),
            ),
          )
          .renderEditable;
      final top = editable
          .getLocalRectForCaret(
            TextPosition(offset: text.indexOf('# Section 70')),
          )
          .top;
      editor.scrollController!.jumpTo(top);
      await tester.pumpAndSettle();
      expect(
        container.read(outlineViewportOffsetProvider),
        greaterThan(text.indexOf('# Section 60')),
      );
      final outline = tester.widget<ListView>(
        find.byKey(const Key('document-outline')),
      );
      expect(outline.controller!.offset, greaterThan(48 * 50));
      expect(find.byKey(const ValueKey('outline-heading-70')), findsOneWidget);
      container
          .read(editorLayoutProvider.notifier)
          .update((s) => s.copyWith(mode: 2));
      await tester.pumpAndSettle();
      final preview = tester.widget<AnchoredMarkdown>(
        find.byKey(const Key('preview')),
      );
      final destination = preview.anchors
          .positions(preview.controller!)
          .firstWhere((p) => p.line == 80)
          .offset;
      preview.controller!.jumpTo(destination);
      await tester.pumpAndSettle();
      final offset = container.read(outlineViewportOffsetProvider)!;
      expect(offset, greaterThanOrEqualTo(text.indexOf('# Section 20')));
      expect(offset, lessThan(text.indexOf('# Section 21')));
      expect(outline.controller!.offset, lessThan(48 * 25));
      expect(find.byKey(const ValueKey('outline-heading-20')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      container.dispose();
      mobileWindow = false;
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    });
  }
}
