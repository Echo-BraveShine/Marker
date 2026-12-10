import 'package:flutter/material.dart' show MaterialApp;
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/providers/workflow_preferences.dart';
import 'package:marker/src/export/export_style.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/main.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/autosave_provider.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/editor_search_state_provider.dart';
import 'package:marker/src/providers/settings_navigation_provider.dart';
import 'package:marker/src/providers/sidebar_provider.dart';
import 'package:marker/src/providers/workbench_editor_provider.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/marker_save_status.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';

class _SaveStatuses extends AutosaveController {
  @override
  Map<String, SaveStatus> build() => {};
  void setStatus(String id, SaveStatus status) =>
      state = {...state, id: status};
}

void main() {
  test(
    'document projection ignores cursor/navigation/layout but tracks content',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      var updates = 0;
      container.listen(workbenchEditorProvider, (_, next) => updates++);
      final editor = container.read(editorProvider.notifier);
      editor.update((s) => s.copyWith(cursorLine: 7, cursorColumn: 3));
      container
          .read(settingsSectionProvider.notifier)
          .select(SettingsSection.shortcuts);
      container
          .read(editorSearchStateProvider.notifier)
          .update(
            (s) => s.copyWith(
              replacement: 'local replacement',
              replaceVisible: true,
            ),
          );
      container.read(workbenchEditorProvider);
      expect(updates, 0);
      editor.setMarkdown('changed');
      expect(container.read(workbenchEditorProvider).markdown, 'changed');
      container
          .read(editorLayoutProvider.notifier)
          .update((s) => s.copyWith(mode: 2));
      expect(container.read(editorLayoutProvider).mode, 2);
      container.read(workbenchEditorProvider);
      expect(updates, 1);
    },
  );

  testWidgets(
    'cursor, save status and resource progress update without rebuilding the editor',
    (tester) async {
      const source = 'A🌿\n中文';
      SharedPreferences.setMockInitialValues({
        'workspaceV1': jsonEncode({
          'documents': [
            {'id': 'status-doc', 'text': source, 'saved': source, 'path': null},
            {
              'id': 'inactive-doc',
              'text': '# Other',
              'saved': '# Other',
              'path': null,
            },
          ],
          'activeId': 'status-doc',
        }),
      });
      desktopWindow = false;
      mobileWindow = false;
      final container = ProviderContainer(
        overrides: [
          mermaidPreviewEnabledProvider.overrideWithValue(false),
          // This test measures widget isolation, not isolate-backed image scans.
          resourceInventoryProvider.overrideWith(
            (ref, input) async => const ResourceInventory([], []),
          ),
          autosaveProvider.overrideWith(_SaveStatuses.new),
        ],
      );
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        container.dispose();
        await tester.binding.setSurfaceSize(null);
        desktopWindow = false;
        mobileWindow = false;
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      await tester.pumpAndSettle();
      CupertinoTextField field() =>
          tester.widget<CupertinoTextField>(find.byKey(const Key('editor')));
      var initial = field();
      final undo = initial.undoController;
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      container.read(themeProvider.notifier).setSidebarWidth(270);
      await tester.pump();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)),
        same(app),
        reason: 'Sidebar resizing must not rebuild the application root',
      );
      expect(field().controller, same(initial.controller));
      initial = field();
      await container
          .read(workflowPreferencesProvider.notifier)
          .update(
            (s) => s.copyWith(
              compressImports: true,
              exportStyle: ExportStyle.values.last,
            ),
          );
      await tester.pump();
      expect(
        field(),
        same(initial),
        reason: 'Image/export preferences do not rebuild the editor',
      );

      initial.controller!.selection = const TextSelection.collapsed(offset: 5);
      await tester.pumpAndSettle();
      expect(
        identical(field(), initial),
        isTrue,
        reason: 'Caret movement must not rebuild the editor widget',
      );
      expect(container.read(editorProvider).cursorLine, 2);
      expect(container.read(editorProvider).cursorColumn, 2);
      final l10n = AppLocalizations.of(
        tester.element(find.byKey(const Key('document-status-bar'))),
      );
      expect(
        find.text(l10n.message(AppMessage.lnValueColValue, {'p0': 2, 'p1': 2})),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('document-statistics'))).data,
        startsWith('5 '),
      );

      final statuses =
          container.read(autosaveProvider.notifier) as _SaveStatuses;
      final id = container.read(workspaceProvider).activeId!;
      statuses.setStatus(id, SaveStatus.saving);
      await tester.pump();
      expect(identical(field(), initial), isTrue);
      expect(
        tester
            .widget<MarkerSaveStatus>(find.byKey(const Key('save-status')))
            .status,
        SaveStatus.saving,
      );
      statuses.setStatus(id, SaveStatus.saved);
      await tester.pump();
      expect(identical(field(), initial), isTrue);

      container.read(workspaceProvider.notifier).remove('inactive-doc');
      await tester.pump();
      expect(
        identical(field(), initial),
        isTrue,
        reason: 'Inactive document list changes must not rebuild the editor',
      );
      expect(find.byKey(const ValueKey('document-inactive-doc')), findsNothing);

      for (final section in [
        SidebarSection.outline,
        SidebarSection.resources,
        SidebarSection.files,
      ]) {
        container.read(sidebarSectionProvider.notifier).select(section);
        await tester.pumpAndSettle();
        expect(
          identical(field(), initial),
          isTrue,
          reason: 'Sidebar panel switching must not rebuild the editor',
        );
      }

      final gate = Completer<void>();
      late void Function(ResourceProgress) report;
      final operation = container.read(resourceUiProvider.notifier).run<void>(
        'Import',
        (token, progress) async {
          report = progress;
          await gate.future;
        },
      );
      await tester.pump();
      final whileBusy = field();
      try {
        report(const ResourceProgress(1, 3, 'image.png'));
        await tester.pump();
        expect(
          identical(field(), whileBusy),
          isTrue,
          reason: 'Progress changes must stay in the footer',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('document-statistics')))
              .data,
          'Import 1/3',
        );
        expect(
          tester.getSize(find.byKey(const Key('document-status-bar'))).height,
          24,
        );
      } finally {
        gate.complete();
        await operation;
      }
      await tester.pumpAndSettle();
      expect(field().undoController, same(undo));
      expect(field().controller!.selection.extentOffset, 5);
    },
  );
}
