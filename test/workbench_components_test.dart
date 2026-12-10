import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/providers/sidebar_provider.dart';
import 'package:marker/src/outline/document_outline.dart';
import 'package:marker/src/theme/marker_colors.dart';
import 'package:marker/src/widgets/workbench_sidebar.dart';
import 'package:marker/src/widgets/sidebar_document_panels.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_toolbar_button.dart';
import 'package:marker/src/widgets/opened_documents_list.dart';
import 'package:marker/src/widgets/workbench_toolbar.dart';

Widget host(ProviderContainer container, Widget child) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: MarkerAppTheme().light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets(
    'toolbar delegates commands and reacts to undo/busy without a home State',
    (tester) async {
      final container = ProviderContainer();
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(restoring: false));
      final undo = UndoHistoryController();
      var undoCalls = 0;
      undo.onUndo.addListener(() => undoCalls++);
      final commands = <String>[];
      await tester.binding.setSurfaceSize(const Size(1600, 800));
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        undo.dispose();
        container.dispose();
        await tester.binding.setSurfaceSize(null);
      });
      await tester.pumpWidget(
        host(
          container,
          WorkbenchToolbar(
            mobile: false,
            undo: undo,
            actions: WorkbenchToolbarActions(
              onNew: () {},
              onOpen: () {},
              onSaveAs: () {},
              onExport: () {},
              onWriting: () {},
              onSearch: () {},
              onChooseTextColor: () {},
              onEquations: () {},
              onMermaid: () {},
              onCommand: (command) => commands.add(command.label),
              onViewMode: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Finder button(String label) => find.byWidgetPredicate(
        (w) => w is MarkerToolbarButton && w.label == label,
      );
      expect(
        tester.widget<MarkerToolbarButton>(button('Undo')).onPressed,
        isNull,
      );
      undo.value = const UndoHistoryValue(canUndo: true);
      await tester.pump();
      await tester.tap(button('Undo'));
      expect(undoCalls, 1);
      await tester.tap(button('Bold'));
      expect(commands, ['粗体']);
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(busy: true));
      await tester.pump();
      expect(
        tester.widget<MarkerToolbarButton>(button('Undo')).onPressed,
        isNull,
      );
      expect(
        tester.widget<MarkerToolbarButton>(button('Bold')).onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'document list owns selection updates and delegates menus/errors',
    (tester) async {
      final container = ProviderContainer();
      final workspace = container.read(workspaceProvider.notifier);
      workspace.add(text: 'one', saved: 'one', path: '/docs/one.md');
      final first = workspace.active!.id;
      workspace.add(text: 'two', saved: 'two', path: '/docs/two.md');
      final second = workspace.active!.id;
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(restoring: false));
      final controller = ScrollController();
      final menus = <String>[];
      final errors = <Object>[];
      var fail = false;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        container.dispose();
      });
      await tester.pumpWidget(
        host(
          container,
          SizedBox(
            width: 220,
            height: 400,
            child: OpenedDocumentsList(
              mobile: false,
              expanded: true,
              controller: controller,
              onSelect: (id) async {
                if (fail) throw StateError('Failed');
                workspace.select(id);
              },
              onActivate: workspace.select,
              onMenu: (doc, position) => menus.add(doc.id),
              onError: errors.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('document-$first')));
      await tester.pump();
      expect(workspace.active!.id, first);
      await tester.tap(find.byKey(ValueKey('document-more-$second')));
      expect(menus, [second]);
      fail = true;
      await tester.tap(find.byKey(ValueKey('document-$second')));
      await tester.pump();
      expect(errors.single, isA<StateError>());
      expect(workspace.active!.id, first);
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(busy: true));
      await tester.pump();
      expect(
        tester
            .widget<CupertinoButton>(find.byKey(ValueKey('document-$second')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'sidebar frame routes panels and keeps its collapsed navigation state',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(restoring: false));
      final sections = <SidebarSection>[];
      var settings = 0;
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        container.dispose();
      });
      await tester.pumpWidget(
        host(
          container,
          SizedBox(
            height: 400,
            child: WorkbenchSidebar(
              mobile: false,
              files: const Text('FILES'),
              resources: const Text('RESOURCES'),
              outline: const Text('OUTLINE'),
              onToggle: () {
                container
                    .read(themeProvider.notifier)
                    .setSidebarExpanded(
                      !container.read(themeProvider).sidebarExpanded,
                    );
              },
              onSettings: () => settings++,
              onSectionSelected: sections.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('document-sidebar'))).width,
        220,
      );
      await tester.tap(find.byKey(const ValueKey('sidebar-section-resources')));
      await tester.pump();
      expect(find.text('RESOURCES'), findsOneWidget);
      expect(sections, [SidebarSection.resources]);
      await tester.tap(find.byKey(const Key('sidebar-files-toggle')));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('document-sidebar'))).width,
        56,
      );
      expect(find.text('FILES'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sidebar-section-resources')),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('sidebar-settings')));
      expect(settings, 1);
      await tester.tap(find.byKey(const Key('sidebar-files-toggle')));
      await tester.pumpAndSettle();
      expect(find.text('RESOURCES'), findsOneWidget);
      container
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(busy: true));
      await tester.pump();
      expect(
        tester
            .widget<CupertinoButton>(
              find.byKey(const Key('sidebar-files-toggle')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'outline pane follows selection locally and gives viewport position precedence',
    (tester) async {
      final container = ProviderContainer();
      const text = '# A\n\n# B';
      final editor = TextEditingController(text: text);
      editor.selection = const TextSelection.collapsed(offset: 0);
      container.read(editorProvider.notifier).setMarkdown(text);
      final selected = <String>[];
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        editor.dispose();
        container.dispose();
      });
      await tester.pumpWidget(
        host(
          container,
          SizedBox(
            width: 220,
            height: 400,
            child: SidebarOutlinePane(
              mobile: false,
              editor: editor,
              onSelect: (h) => selected.add(h.title),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Color? color(String title) =>
          tester.widget<Text>(find.text(title)).style?.color;
      expect(color('A'), MarkerColors.light.textAccent);
      editor.selection = TextSelection.collapsed(offset: text.length);
      await tester.pumpAndSettle();
      expect(color('B'), MarkerColors.light.textAccent);
      container.read(outlineViewportOffsetProvider.notifier).set(0);
      await tester.pumpAndSettle();
      expect(color('A'), MarkerColors.light.textAccent);
      container.read(outlineViewportOffsetProvider.notifier).set(null);
      await tester.pumpAndSettle();
      expect(color('B'), MarkerColors.light.textAccent);
      await tester.tap(find.text('B'));
      expect(selected, ['B']);
      expect(tester.takeException(), isNull);
    },
  );
}
