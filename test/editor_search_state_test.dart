import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_search_state_provider.dart';
import 'package:marker/src/providers/settings_navigation_provider.dart';
import 'package:marker/src/providers/workbench_editor_provider.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/editor_search.dart';

void main() {
  test(
    'search close/reopen retains options without changing document or layout state',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final editor = container.read(editorProvider);
      final search = container.read(editorSearchStateProvider.notifier);
      var documentChanges = 0, layoutChanges = 0, highlightChanges = 0;
      container.listen(editorProvider, (_, next) => documentChanges++);
      container.listen(workbenchEditorProvider, (_, next) => layoutChanges++);
      container.listen(
        editorSearchHighlightsProvider,
        (_, next) => highlightChanges++,
      );
      search.update(
        (s) => s.copyWith(
          searchQuery: 'word',
          replacement: 'value',
          searchRegex: true,
        ),
      );
      search.open(replace: true);
      search.close();
      search.open();
      final state = container.read(editorSearchStateProvider);
      expect(state.searchVisible, isTrue);
      expect(state.replaceVisible, isFalse);
      expect(state.searchQuery, 'word');
      expect(state.replacement, 'value');
      expect(state.searchRegex, isTrue);
      expect(container.read(editorProvider), same(editor));
      expect(documentChanges, 0);
      expect(layoutChanges, 0);
      container.read(editorSearchHighlightsProvider);
      expect(highlightChanges, greaterThan(0));
      highlightChanges = 0;
      search.update(
        (s) => s.copyWith(replacement: 'local', replaceVisible: true),
      );
      container.read(editorSearchHighlightsProvider);
      expect(highlightChanges, 0);
      container
          .read(settingsSectionProvider.notifier)
          .select(SettingsSection.about);
      expect(container.read(settingsSectionProvider), SettingsSection.about);
      expect(documentChanges, 0);
      expect(layoutChanges, 0);
      expect(container.read(editorSearchStateProvider).searchQuery, 'word');
    },
  );

  testWidgets(
    'search bar listens to editor selection/text and synchronizes external query changes',
    (tester) async {
      final container = ProviderContainer();
      final search = container.read(editorSearchStateProvider.notifier);
      search.update(
        (s) => s.copyWith(
          searchVisible: true,
          replaceVisible: true,
          searchQuery: 'one',
        ),
      );
      final editor = TextEditingController(text: 'one two one');
      final focus = FocusNode();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        focus.dispose();
        editor.dispose();
        container.dispose();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: MarkerAppTheme().light(),
            home: Scaffold(
              body: SizedBox(
                width: 700,
                child: EditorSearchBar(
                  editor: editor,
                  queryFocus: focus,
                  onNext: () {},
                  onPrevious: () {},
                  onQuery: () {},
                  onReplace: () {},
                  onReplaceAll: () {},
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0/2'), findsOneWidget);
      editor.selection = const TextSelection(baseOffset: 0, extentOffset: 3);
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      editor.text = 'changed';
      await tester.pumpAndSettle();
      expect(find.text('0/0'), findsOneWidget);
      search.update(
        (s) => s.copyWith(searchQuery: 'changed', replacement: 'next'),
      );
      await tester.pumpAndSettle();
      final query = tester
          .widget<CupertinoTextField>(find.byKey(const Key('search-query')))
          .controller!;
      final replacement = tester
          .widget<CupertinoTextField>(
            find.byKey(const Key('search-replacement')),
          )
          .controller!;
      expect(query.text, 'changed');
      expect(replacement.text, 'next');
      expect(find.text('0/1'), findsOneWidget);
      query.value = const TextEditingValue(
        text: 'changed',
        selection: TextSelection.collapsed(offset: 3),
        composing: TextRange(start: 0, end: 3),
      );
      search.update((s) => s.copyWith(replacement: 'other'));
      await tester.pumpAndSettle();
      expect(query.selection.extentOffset, 3);
      expect(query.value.composing, const TextRange(start: 0, end: 3));
      expect(replacement.text, 'other');
      expect(tester.takeException(), isNull);
    },
  );
}
