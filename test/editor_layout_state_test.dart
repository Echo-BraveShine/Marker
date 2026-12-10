import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/document_session_provider.dart';
import 'package:marker/src/providers/workbench_editor_provider.dart';

void main() {
  test(
    'layout changes never mutate document content, dirty state or cursor',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(editorProvider.notifier)
          .update(
            (s) => s.copyWith(
              markdown: 'draft',
              saved: 'original',
              path: '/docs/note.md',
              cursorLine: 3,
              cursorColumn: 4,
            ),
          );
      final original = container.read(editorProvider);
      var documentChanges = 0, projectionChanges = 0;
      container.listen(editorProvider, (_, next) => documentChanges++);
      container.listen(
        workbenchEditorProvider,
        (_, next) => projectionChanges++,
      );
      final layout = container.read(editorLayoutProvider.notifier);
      layout.update(
        (s) => s.copyWith(
          fontSize: 20,
          serif: true,
          mode: 2,
          ratio: .7,
          toolbarExpanded: true,
        ),
      );
      layout.restoreDocumentView(mode: 0, ratio: .3);
      final restored = container.read(editorLayoutProvider);
      expect(restored.mode, 0);
      expect(restored.ratio, .3);
      expect(restored.fontSize, 20);
      expect(restored.serif, isTrue);
      expect(restored.toolbarExpanded, isTrue);
      layout.restoreDocumentView();
      expect(container.read(editorLayoutProvider), restored);
      container.read(workbenchEditorProvider);
      expect(container.read(editorProvider), same(original));
      expect(original.dirty, isTrue);
      expect(documentChanges, 0);
      expect(projectionChanges, 0);
    },
  );

  test(
    'session metadata restores only mode and ratio across restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      var container = ProviderContainer();
      addTearDown(() => container.dispose());
      final sessions = container.read(documentSessionsProvider.notifier);
      await sessions.ready;
      container
          .read(editorLayoutProvider.notifier)
          .update(
            (s) => s.copyWith(
              fontSize: 22,
              serif: true,
              toolbarExpanded: true,
              mode: 2,
              ratio: .65,
            ),
          );
      final layout = container.read(editorLayoutProvider);
      sessions.remember(
        'note',
        DocumentSession(mode: layout.mode, ratio: layout.ratio),
      );
      await sessions.save();
      container.dispose();
      container = ProviderContainer();
      await container.read(documentSessionsProvider.notifier).ready;
      final session = container.read(documentSessionsProvider)['note']!;
      container
          .read(editorLayoutProvider.notifier)
          .restoreDocumentView(mode: session.mode, ratio: session.ratio);
      final restored = container.read(editorLayoutProvider);
      expect(restored.mode, 2);
      expect(restored.ratio, .65);
      expect(restored.fontSize, 14);
      expect(restored.serif, isFalse);
      expect(restored.toolbarExpanded, isFalse);
      expect(container.read(editorProvider).dirty, isFalse);
    },
  );
}
