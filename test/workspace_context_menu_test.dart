import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/widgets/marker_context_menu.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> waitMenu(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 30));
    if (find.byKey(const Key('anchored-context-menu')).evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'workspace menus anchor to buttons/pointers and remain within the window',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-context-menu-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      final directory = p.join(root.path, 'notes');
      final document = p.join(root.path, 'note.md');
      final image = p.join(root.path, 'photo.png');
      await tester.runAsync(() async {
        await Directory(directory).create();
        await File(document).writeAsString('# Document');
        await File(image).writeAsString('fixture');
      });
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': root.path,
      });
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      const size = Size(844, 390);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          mermaidPreviewEnabledProvider.overrideWithValue(false),
          resourceInventoryProvider.overrideWith(
            (ref, input) async => const ResourceInventory([], []),
          ),
          folderEntriesProvider.overrideWith(
            (ref, path) async => Directory(path).listSync(followLinks: false),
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
      await tester.pumpAndSettle();
      void check(Offset anchor) {
        final bounds = tester.getRect(
          find.byKey(const Key('anchored-context-menu')),
        );
        expect((bounds.left - anchor.dx).abs(), lessThan(8));
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(size.width));
        expect(bounds.bottom, lessThanOrEqualTo(size.height));
      }

      Future<void> dismiss() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('anchored-context-menu')), findsNothing);
      }

      final before = container.read(workspaceProvider);
      for (final key in [
        'workspace-root-menu',
        'workspace-menu:$directory',
        'workspace-menu:$document',
        'workspace-menu:$image',
      ]) {
        final button = find.byKey(ValueKey(key));
        final anchor = tester.getRect(button).bottomLeft;
        await tester.tap(button);
        await waitMenu(tester);
        check(anchor);
        if (key == 'workspace-menu:$document') {
          expect(
            find.byKey(const Key('context-menu-entry-workspace')),
            findsNothing,
          );
        }
        await dismiss();
        final after = container.read(workspaceProvider);
        expect(after.activeId, before.activeId);
        expect(
          after.documents.map((d) => d.id),
          before.documents.map((d) => d.id),
        );
        expect(
          after.documents.map((d) => d.text),
          before.documents.map((d) => d.text),
        );
      }
      // Deleting an unopened file may prompt, but cancellation must not open it.
      await tester.tap(find.byKey(ValueKey('workspace-menu:$document')));
      await waitMenu(tester);
      await tester.tap(find.byKey(const Key('context-menu-entry-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dialog-close')));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).activeId, before.activeId);
      expect(
        container.read(workspaceProvider).documents.length,
        before.documents.length,
      );
      expect(await tester.runAsync(() => File(document).exists()), isTrue);
      await tester.tap(find.byKey(const Key('workspace-root-name')));
      await tester.pumpAndSettle();
      expect(container.read(folderTargetProvider), root.path);
      await tester.tap(find.byKey(ValueKey('workspace-entry:$directory')));
      await tester.pumpAndSettle();
      expect(container.read(folderTargetProvider), directory);
      expect(find.byKey(const Key('workspace-creation-target')), findsNothing);
      final row = find.byKey(ValueKey('workspace-entry:$directory'));
      final pointer = tester.getRect(row).center;
      await tester.tapAt(pointer, buttons: kSecondaryMouseButton);
      await waitMenu(tester);
      check(pointer);
      await dismiss();
      await tester.longPressAt(pointer);
      await waitMenu(tester);
      check(pointer);
      await dismiss();
      final edgeMenu = showMarkerContextMenu(
        context: tester.element(row),
        position: const Offset(840, 386),
        entries: [
          ('one', 'Menu item', CupertinoIcons.doc_text),
          ('delete', 'Delete', CupertinoIcons.trash),
        ],
      );
      await tester.pumpAndSettle();
      final bounds = tester.getRect(
        find.byKey(const Key('anchored-context-menu')),
      );
      expect(bounds.right, lessThanOrEqualTo(size.width));
      expect(bounds.bottom, lessThanOrEqualTo(size.height));
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await edgeMenu, isNull);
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
