import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/document_workspace.dart';
import 'package:marker/src/mobile/mobile_path_restore.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'support/file_cleanup.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAIAAAASFvFNAAAAFElEQVR4nGM0qfjGAAZMEIqBgQEAHN4BptKOUnYAAAAASUVORK5CYII=';
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 220; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 30));
    if (done()) return;
  }
  expect(done(), isTrue);
}

void main() {
  testWidgets(
    'manual workspace creation previews, cancels safely and keeps the document selected',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('marker-workspace-create-ui-'),
      ))!;
      mobileWindow = {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }.contains(defaultTargetPlatform);
      addTearDown(() => mobileWindow = false);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tester.binding.imageCache.clear();
        tester.binding.imageCache.clearLiveImages();
        await tester.pump();
        await tester.runAsync(
          () => withWindowsFileLockRetry(() => root.delete(recursive: true)),
        );
      });
      final document = p.join(root.path, 'Note.md');
      final photo = p.join(root.path, 'shared', '照片.png');
      const text = '# Note\n\n![photo](shared/%E7%85%A7%E7%89%87.png)\n';
      await tester.runAsync(() async {
        await File(photo).parent.create(recursive: true);
        await File(photo).writeAsBytes(base64Decode(_png));
        await File(document).writeAsString(text);
      });
      SharedPreferences.setMockInitialValues({
        if (mobileWindow) 'mobileImportsV1': jsonEncode({'opened': 'Note.md'}),
        'workspaceV1': jsonEncode({
          'activeId': 'note',
          'documents': [
            {'id': 'note', 'path': document, 'text': text, 'saved': text},
          ],
        }),
      });
      final container = ProviderContainer(
        overrides: [
          if (mobileWindow)
            mobileDocumentsRootProvider.overrideWith((ref) async => root.path),
          mermaidPreviewEnabledProvider.overrideWithValue(false),
          resourceInventoryProvider.overrideWith(
            (ref, input) async => const ResourceInventory([], []),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.binding.setSurfaceSize(const Size(1000, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      await _until(
        tester,
        () =>
            find
                .byKey(const ValueKey('document-more-note'))
                .evaluate()
                .isNotEmpty &&
            !tester
                .widget<CupertinoTextField>(find.byKey(const Key('editor')))
                .readOnly,
      );
      Future<void> openReview() async {
        await tester.tap(find.byKey(const ValueKey('document-more-note')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('context-menu-entry-createWorkspace')),
        );
        await _until(
          tester,
          () => find
              .byKey(const Key('workspace-review-panel'))
              .evaluate()
              .isNotEmpty,
        );
        await tester.pumpAndSettle();
      }

      await openReview();
      final target = p.join(root.path, 'Note', 'Note.md');
      expect(
        tester
            .widget<Text>(find.byKey(const Key('workspace-target-path')))
            .data,
        target,
      );
      expect(await tester.runAsync(() => File(document).exists()), isTrue);
      expect(
        await tester.runAsync(() => Directory(p.dirname(target)).exists()),
        isFalse,
      );
      await tester.tap(find.byKey(const Key('dialog-close')));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).documents.single.path, document);
      await openReview();
      final create = find
          .descendant(
            of: find.byKey(const Key('workspace-review-panel')),
            matching: find.byType(CupertinoButton),
          )
          .last;
      await tester.tap(create);
      await _until(
        tester,
        () =>
            container.read(workspaceProvider).documents.single.path == target &&
            !container.read(resourceUiProvider).busy &&
            !tester
                .widget<CupertinoTextField>(find.byKey(const Key('editor')))
                .readOnly,
      );
      for (var i = 0; i < 35; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).activeId, 'note');
      expect(
        container.read(workspaceProvider).documents.single.text,
        contains('assets/'),
      );
      expect(await tester.runAsync(() => File(document).exists()), isFalse);
      expect(await tester.runAsync(() => File(photo).exists()), isTrue);
      expect(
        await tester.runAsync(() => DocumentWorkspace.isManaged(target)),
        isTrue,
      );
      if (mobileWindow) {
        final prefs = await SharedPreferences.getInstance();
        expect(
          (jsonDecode(prefs.getString('mobileImportsV1')!) as Map)['opened'],
          p.join('Note', 'Note.md'),
        );
      }
      expect(tester.takeException(), isNull);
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
