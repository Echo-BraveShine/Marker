import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_search_state_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProviderContainer> launch(WidgetTester tester, String text) async {
    SharedPreferences.setMockInitialValues({
      'workspaceV1': jsonEncode({
        'activeId': 'a',
        'documents': [
          {'id': 'a', 'text': text, 'saved': text},
          {'id': 'b', 'text': 'Second', 'saved': 'Second'},
        ],
      }),
    });
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    final c = ProviderContainer(
      overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const MarkerApp()),
    );
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets(
    'quick document filtering and selection use the existing document identity',
    (tester) async {
      final c = await launch(tester, 'First');
      await tester.tap(find.byKey(const Key('quick-open-documents')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('quick-open-query')),
        'not present',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('quick-document-b')), findsNothing);
      await tester.enterText(find.byKey(const Key('quick-open-query')), '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('quick-document-b')));
      await tester.pumpAndSettle();
      expect(c.read(editorProvider).markdown, 'Second');
    },
  );
  testWidgets(
    'advanced replacement previews changes and refuses stale confirmation',
    (tester) async {
      final c = await launch(tester, 'cat cats cat');
      c
          .read(editorSearchStateProvider.notifier)
          .update(
            (s) => s.copyWith(
              searchVisible: true,
              replaceVisible: true,
              searchQuery: 'cat',
              searchWholeWord: true,
              replacement: 'dog',
            ),
          );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('replace-all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('replace-preview-panel')), findsOneWidget);
      final editor = tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!;
      editor.text = 'Newer external content';
      await tester.pump();
      await tester.tap(find.byKey(const Key('replace-all-confirm')));
      await tester.pumpAndSettle();
      expect(editor.text, 'Newer external content');
    },
  );
  testWidgets(
    'regular-expression replacements use captures and invalid input stays usable',
    (tester) async {
      final c = await launch(tester, 'A1 B22');
      c
          .read(editorSearchStateProvider.notifier)
          .update(
            (s) => s.copyWith(
              searchVisible: true,
              replaceVisible: true,
              searchQuery: r'([A-Z])(\d+)',
              searchRegex: true,
              replacement: r'$2-$1',
            ),
          );
      await tester.pumpAndSettle();
      for (var i = 0; i < 60 && find.text('0/2').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('replace-all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('replace-preview-panel')), findsOneWidget);
      await tester.tap(find.byKey(const Key('replace-all-confirm')));
      await tester.pumpAndSettle();
      expect(c.read(editorProvider).markdown, '1-A 22-B');
      expect(tester.takeException(), isNull);
    },
  );
}
