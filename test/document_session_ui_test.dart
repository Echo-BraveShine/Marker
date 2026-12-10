import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/document_session_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'switching and restarting preserve each document selection, viewport, mode and split ratio',
    (tester) async {
      final text = List.generate(
        150,
        (i) => 'Paragraph $i with **Markdown** and 中文.',
      ).join('\n\n');
      SharedPreferences.setMockInitialValues({
        'workspaceV1': jsonEncode({
          'activeId': 'a',
          'documents': [
            {'id': 'a', 'text': text, 'saved': text},
            {'id': 'b', 'text': 'Second\n\n$text', 'saved': 'Second\n\n$text'},
          ],
        }),
      });
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      ProviderContainer create() => ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      var c = create();
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const MarkerApp()),
      );
      await tester.pumpAndSettle();
      CupertinoTextField editor() =>
          tester.widget(find.byKey(const Key('editor')));
      editor().controller!.selection = const TextSelection(
        baseOffset: 60,
        extentOffset: 70,
      );
      editor().scrollController!.jumpTo(1000);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('document-b')));
      await tester.pumpAndSettle();
      expect(editor().controller!.text, startsWith('Second'));
      c
          .read(editorLayoutProvider.notifier)
          .update((s) => s.copyWith(mode: 2, ratio: .7));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('document-a')));
      await tester.pumpAndSettle();
      expect(c.read(editorLayoutProvider).mode, 1);
      expect(c.read(editorLayoutProvider).ratio, .5);
      expect(
        editor().controller!.selection,
        const TextSelection(baseOffset: 60, extentOffset: 70),
      );
      expect(editor().scrollController!.offset, closeTo(1000, 40));
      expect(c.read(documentSessionsProvider)['b']?.mode, 2);
      expect(c.read(documentSessionsProvider)['b']?.ratio, .7);
      await c.read(documentSessionsProvider.notifier).save();
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      c = create();
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const MarkerApp()),
      );
      await tester.pumpAndSettle();
      expect(editor().controller!.selection.extentOffset, 70);
      expect(editor().scrollController!.offset, greaterThan(900));
      expect(c.read(editorLayoutProvider).mode, 1);
      expect(c.read(editorLayoutProvider).ratio, .5);
      await tester.tap(find.byKey(const ValueKey('document-b')));
      await tester.pumpAndSettle();
      expect(c.read(editorLayoutProvider).mode, 2);
      expect(c.read(editorLayoutProvider).ratio, .7);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
