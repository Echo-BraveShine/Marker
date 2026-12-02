import 'dart:convert';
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
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'assets folder displays images and opens preview without opening a text document',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-assets-open-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      final assets = p.join(root.path, 'note.assets');
      final image = p.join(assets, '中文 空格 #%.png');
      final entries = await tester.runAsync(() async {
        await Directory(assets).create();
        await File(image).writeAsBytes(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAIAAAASFvFNAAAAFElEQVR4nGM0qfjGAAZMEIqBgQEAHN4BptKOUnYAAAAASUVORK5CYII=',
          ),
        );
        return {
          root.path: await readFolderEntries(root.path),
          assets: await readFolderEntries(assets),
        };
      });
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': root.path,
      });
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          mermaidPreviewEnabledProvider.overrideWithValue(false),
          resourceInventoryProvider.overrideWith(
            (ref, input) async => const ResourceInventory([], []),
          ),
          folderEntriesProvider.overrideWith(
            (ref, path) async => entries![path] ?? [],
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
      await tester.enterText(find.byKey(const Key('editor')), '# Keep editing');
      await tester.pumpAndSettle();
      final before = container.read(workspaceProvider);
      final l10n = AppLocalizations.of(
        tester.element(find.byKey(const Key('document-sidebar'))),
      );
      await tester.tap(find.byKey(ValueKey('workspace-entry:$assets')));
      await tester.pumpAndSettle();
      expect(find.text(p.basename(image)), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('workspace-entry:$image')));
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 30));
      }
      final dialog = find.byKey(const Key('image-preview-dialog'));
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.byType(RawImage)),
        findsOneWidget,
      );
      expect(find.text(l10n.message(AppMessage.locateInEditor)), findsNothing);
      expect(
        container.read(workspaceProvider).documents.length,
        before.documents.length,
      );
      expect(container.read(workspaceProvider).activeId, before.activeId);
      await tester.tap(find.text(l10n.message(AppMessage.more)));
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.message(AppMessage.copyReferencePath)),
        findsNothing,
      );
      expect(find.text(l10n.rename), findsNothing);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CupertinoTextField>(find.byKey(const Key('editor')))
            .controller!
            .text,
        '# Keep editing',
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
