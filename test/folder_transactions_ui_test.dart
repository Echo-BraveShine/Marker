import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_text_dialog.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class _Trash extends ResourcePlatform {
  @override
  Future<void> trash(String path, {bool directory = false}) async {
    if (directory) {
      await Directory(path).delete(recursive: true);
    } else {
      await File(path).delete();
    }
  }
}

Future<void> frames(WidgetTester tester, [int count = 35]) async {
  for (var i = 0; i < count; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> until(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await frames(tester, 1);
  }
  expect(finder, findsOneWidget);
  await frames(tester);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'document rename keeps assets and workspace references consistent',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-folder-flow-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      final notes = p.join(root.path, 'notes');
      final archive = p.join(root.path, 'archive');
      final index = p.join(root.path, 'index.md');
      await tester.runAsync(() async {
        await Directory(p.join(notes, 'assets')).create(recursive: true);
        await Directory(archive).create();
        await File(
          p.join(notes, 'assets/photo.png'),
        ).writeAsString('preserved resource');
        await File(p.join(notes, 'a.md')).writeAsString('[home](../index.md)');
        await File(index).writeAsString('[note](notes/a.md)');
      });
      mobileWindow = {
        TargetPlatform.android,
        TargetPlatform.iOS,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      await tester.binding.setSurfaceSize(const Size(1000, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': root.path,
      });
      final container = ProviderContainer(
        overrides: [
          resourcePlatformProvider.overrideWithValue(_Trash()),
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
      await tester.tap(find.byKey(ValueKey('workspace-entry:$index')));
      await frames(tester);
      await tester.tap(find.byKey(ValueKey('workspace-entry:$notes')));
      await frames(tester);
      await tester.tap(
        find.byKey(ValueKey('workspace-entry:${p.join(notes, 'a.md')}')),
      );
      await frames(tester);
      final movedId = container.read(workspaceProvider).activeId!;
      await tester.tap(
        find.byKey(ValueKey('workspace-menu:${p.join(notes, 'a.md')}')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.rename));
      await until(tester, find.byType(ResourceTextDialog));
      await tester.enterText(
        find.byKey(const Key('resource-text-input')),
        'renamed.md',
      );
      await tester.tap(find.text(l10n.message(AppMessage.continueText)));
      await until(tester, find.byKey(const Key('folder-change-confirmation')));
      await tester.tap(find.text(l10n.message(AppMessage.continueText)));
      await frames(tester, 60);
      final renamed = p.join(notes, 'renamed.md');
      for (
        var i = 0;
        i < 250 &&
            container
                    .read(workspaceProvider)
                    .documents
                    .firstWhere((d) => d.id == movedId)
                    .path !=
                renamed;
        i++
      ) {
        await frames(tester, 1);
      }
      await frames(tester);

      expect(
        container
            .read(workspaceProvider)
            .documents
            .firstWhere((d) => d.id == movedId)
            .path,
        renamed,
      );
      expect(
        await tester.runAsync(() => File(index).readAsString()),
        '[note](notes/renamed.md)',
      );
      expect(
        await tester.runAsync(
          () => File(p.join(notes, 'assets/photo.png')).readAsString(),
        ),
        'preserved resource',
      );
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
