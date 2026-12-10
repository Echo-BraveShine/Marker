import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marker/src/providers/preview_render_provider.dart';

void main() {
  testWidgets(
    'editor stays live, preview batches input and hidden preview resumes fresh',
    (tester) async {
      const initial = '# Initial\n\nOriginal';
      SharedPreferences.setMockInitialValues({
        'workspaceV1': jsonEncode({
          'documents': [
            {
              'id': 'schedule',
              'text': initial,
              'saved': initial,
              'path': null,
              'lastEdited': 1,
            },
          ],
          'activeId': 'schedule',
        }),
      });
      final c = ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const MarkerApp()),
      );
      await tester.pumpAndSettle();
      final editor = tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!;
      editor.text = '# Updated\n\nLatest';
      await tester.pump();
      expect(c.read(editorProvider).markdown, editor.text);
      expect(
        tester.widget<AnchoredMarkdown>(find.byKey(const Key('preview'))).data,
        initial,
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.widget<AnchoredMarkdown>(find.byKey(const Key('preview'))).data,
        editor.text,
      );
      c.read(editorLayoutProvider.notifier).update((s) => s.copyWith(mode: 0));
      await tester.pump();
      final snapshot = c.read(previewRenderProvider);
      editor.text = '# Written while preview is hidden';
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.read(previewRenderProvider), snapshot);
      c.read(editorLayoutProvider.notifier).update((s) => s.copyWith(mode: 1));
      await tester.pump();
      expect(
        tester.widget<AnchoredMarkdown>(find.byKey(const Key('preview'))).data,
        editor.text,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      c.dispose();
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'rapid input coalesces and cursor-only notifications keep the deadline',
    (tester) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final control = c.read(previewRenderProvider.notifier);
      final original = c.read(previewRenderProvider);
      control.request('first');
      await tester.pump(const Duration(milliseconds: 60));
      control.request('latest');
      await tester.pump(const Duration(milliseconds: 60));
      control.request('latest');
      expect(c.read(previewRenderProvider), original);
      await tester.pump(const Duration(milliseconds: 60));
      expect(c.read(previewRenderProvider), 'latest');
    },
  );
  testWidgets(
    'IME intermediate text is withheld and commits after composition ends',
    (tester) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final control = c.read(previewRenderProvider.notifier);
      control.request('baseline', immediate: true);
      control.request('zhong', composing: true);
      await tester.pump(const Duration(seconds: 1));
      expect(c.read(previewRenderProvider), 'baseline');
      control.request('中文');
      await tester.pump(const Duration(milliseconds: 120));
      expect(c.read(previewRenderProvider), '中文');
    },
  );
  testWidgets('document switch and hidden preview cancel stale pending work', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final control = c.read(previewRenderProvider.notifier);
    control.request('old pending');
    control.request('new document', immediate: true);
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(previewRenderProvider), 'new document');
    control.request('hidden work');
    control.cancelPending();
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(previewRenderProvider), 'new document');
  });
}
