import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/mobile/mobile_path_restore.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'workspace follows current document and list restores selected row',
    (tester) async {
      final temporary = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-current-workspace-'),
      ))!;
      addTearDown(() => temporary.delete(recursive: true));
      final root = p.join(temporary.path, 'current');
      final other = p.join(temporary.path, 'previous');
      final path = p.join(root, 'selected.md');
      await tester.runAsync(() async {
        await Directory(root).create();
        await Directory(other).create();
        await File(path).writeAsString('# Current');
      });
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': temporary.path,
        'workspaceV1': jsonEncode({
          'activeId': 'current',
          'documents': [
            for (var i = 0; i < 24; i++)
              {'id': 'draft$i', 'text': '', 'saved': '', 'path': null},
            {
              'id': 'current',
              'path': path,
              'text': '# Current',
              'saved': '# Current',
            },
          ],
        }),
      });
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      await tester.binding.setSurfaceSize(const Size(1000, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          if (mobileWindow)
            mobileDocumentsRootProvider.overrideWith(
              (ref) async => temporary.path,
            ),
          mermaidPreviewEnabledProvider.overrideWithValue(false),
          resourceInventoryProvider.overrideWith(
            (ref, input) async => const ResourceInventory([], []),
          ),
          folderEntriesProvider.overrideWith(
            (ref, path) async => Directory(path).listSync(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.runAsync(() => container.read(folderRootProvider.future));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      Future<void> frames() async {
        for (var i = 0; i < 35; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.pumpAndSettle();
      }

      await frames();
      if (find
          .byKey(const Key('sidebar-open-documents-tab'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
      } else {
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('document-more-current')),
          400,
          scrollable: find.descendant(
            of: find.byKey(const PageStorageKey('opened-documents-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('document-more-current')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('context-menu-entry-workspace')));
      await frames();
      expect(container.read(folderRootProvider).asData?.value, root);
      expect(container.read(folderTargetProvider), root);
      expect(find.byKey(ValueKey('workspace-entry:$path')), findsOneWidget);
      expect(container.read(workspaceProvider).activeId, 'current');
      expect(find.byKey(const Key('folder-document-title')), findsNothing);
      expect(find.byKey(const Key('folder-document-more')), findsNothing);
      expect(
        (tester
                    .getRect(find.byKey(const Key('workspace-root-name')))
                    .center
                    .dy -
                tester
                    .getRect(
                      find.byKey(const Key('sidebar-open-documents-tab')),
                    )
                    .center
                    .dy)
            .abs(),
        lessThan(1),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('workspace-root-name'))).data,
        'current',
      );
      await tester.tap(find.byKey(const Key('workspace-root-menu')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('context-menu-entry-workspace')),
        findsNothing,
      );
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();

      if (find
          .byKey(const Key('sidebar-open-documents-tab'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
      } else {
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('document-more-current')),
          400,
          scrollable: find.descendant(
            of: find.byKey(const PageStorageKey('opened-documents-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      await frames();
      final row = find.byKey(const ValueKey('document-current'));
      expect(row.hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('sidebar-open-documents-tab')), findsNothing);
      expect(find.byKey(const Key('folder-document-title')), findsNothing);
      expect(find.byKey(const Key('sidebar-workspace-tab')), findsNothing);
      expect(find.byKey(const Key('workspace-creation-target')), findsNothing);
      final selected = find.ancestor(
        of: row,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
      );
      expect(selected, findsOneWidget);
      final list = find.byKey(const PageStorageKey('opened-documents-scroll'));
      await tester.drag(list, const Offset(0, 1000));
      await tester.pumpAndSettle();
      if (find
          .byKey(const Key('sidebar-open-documents-tab'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
      } else {
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('document-more-current')),
          400,
          scrollable: find.descendant(
            of: find.byKey(const PageStorageKey('opened-documents-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('document-more-current')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('context-menu-entry-workspace')));
      await frames();
      if (find
          .byKey(const Key('sidebar-open-documents-tab'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
      } else {
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('document-more-current')),
          400,
          scrollable: find.descendant(
            of: find.byKey(const PageStorageKey('opened-documents-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      await frames();
      expect(row.hitTestable(), findsOneWidget);
      expect(container.read(workspaceProvider).activeId, 'current');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
