import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> ioFrames(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  testWidgets(
    'workspace menus omit directory management and toolbar creates a document',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-folder-actions-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      await tester.binding.setSurfaceSize(const Size(900, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': root.path,
      });
      final container = ProviderContainer(
        overrides: [
          mermaidPreviewEnabledProvider.overrideWithValue(false),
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
      final l10n = AppLocalizations.of(
        tester.element(find.byKey(const Key('document-sidebar'))),
      );
      final directory = p.join(root.path, '资料');
      await tester.runAsync(() => Directory(directory).create());
      container.invalidate(folderEntriesProvider);
      await ioFrames(tester);
      for (final menu in ['workspace-root-menu', 'workspace-menu:$directory']) {
        await tester.tap(find.byKey(ValueKey(menu)));
        await tester.pumpAndSettle();
        for (final action in ['choose', 'folder', 'move', 'rename', 'delete']) {
          expect(
            find.byKey(ValueKey('context-menu-entry-$action')),
            findsNothing,
          );
        }
        expect(
          find.byKey(const Key('context-menu-entry-refresh')),
          findsOneWidget,
        );
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
      }
      final input = find.byKey(const Key('new-document-name'));
      await tester.tap(find.byKey(ValueKey('workspace-entry:$directory')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('workspace-menu:$directory')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('context-menu-entry-document')));
      await tester.pumpAndSettle();
      await tester.enterText(input, '新笔记');
      await tester.runAsync(() async {
        await tester.tap(find.text(l10n.message(AppMessage.createDocument)));
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      await ioFrames(tester);
      expect(
        await tester.runAsync(
          () => File(p.join(directory, '新笔记.md')).readAsString(),
        ),
        '',
      );
      expect(find.text('新笔记.md'), findsWidgets);
      // Cancelled creation must not leave a file behind or replace the editor.
      await tester.tap(find.byKey(ValueKey('workspace-menu:$directory')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('context-menu-entry-document')));
      await ioFrames(tester);
      await tester.pumpAndSettle();
      await tester.enterText(input, '取消.md');
      await tester.tap(find.byKey(const Key('dialog-close')));
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(() => File(p.join(directory, '取消.md')).exists()),
        isFalse,
      );
      // The same document actions are reachable from each tree row on all platforms.
      await tester.tap(
        find.byKey(ValueKey('workspace-menu:${p.join(directory, '新笔记.md')}')),
      );
      await ioFrames(tester);
      await tester.pumpAndSettle();
      expect(find.text(l10n.rename), findsOneWidget);
      expect(find.byKey(const Key('context-menu-entry-move')), findsNothing);
      expect(find.text(l10n.closeDocument), findsOneWidget);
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
