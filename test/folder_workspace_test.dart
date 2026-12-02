import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:marker/main.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'expanded directory refreshes after an external file is added',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'marker-folder-watch-',
      );
      final container = ProviderContainer();
      addTearDown(() async {
        container.dispose();
        await root.delete(recursive: true);
      });
      final updated = Completer<void>();
      container.listen(folderEntriesProvider(root.path), (_, next) {
        if (next.asData?.value.any(
                  (entry) => p.basename(entry.path) == 'external.md',
                ) ==
                true &&
            !updated.isCompleted) {
          updated.complete();
        }
      });
      await container.read(folderEntriesProvider(root.path).future);
      await File(p.join(root.path, 'external.md')).writeAsString('# external');
      await updated.future.timeout(const Duration(seconds: 4));
    },
  );

  testWidgets('restored folder opens the original Markdown document', (
    tester,
  ) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('marker-folder-ui-'),
    ))!;
    addTearDown(() => root.delete(recursive: true));
    await tester.runAsync(
      () => File(
        p.join(root.path, 'folder-note.md'),
      ).writeAsString('# Folder document'),
    );
    SharedPreferences.setMockInitialValues({'folderWorkspaceRoot': root.path});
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
      UncontrolledProviderScope(container: container, child: const MarkerApp()),
    );
    await tester.runAsync(
      () => container.read(folderEntriesProvider(root.path).future),
    );
    await tester.pumpAndSettle();
    expect(find.text('folder-note.md'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.text('folder-note.md')));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!
          .text,
      '# Folder document',
    );
    expect(
      await tester.runAsync(
        () => File(p.join(root.path, 'folder-note.md')).readAsString(),
      ),
      '# Folder document',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'folder tree shows Markdown/images, filters hidden/unsupported files and sorts naturally',
    () async {
      final root = await Directory.systemTemp.createTemp('marker-folder-');
      addTearDown(() => root.delete(recursive: true));
      await Directory(p.join(root.path, '资料')).create();
      for (final name in [
        'note10.md',
        'note2.MD',
        'note1.markdown',
        '.hidden.md',
        'photo.png',
        'ignored.bin',
      ]) {
        await File(p.join(root.path, name)).writeAsString('sample');
      }
      final entries = await readFolderEntries(root.path);
      expect(entries.map((e) => p.basename(e.path)), [
        '资料',
        'note1.markdown',
        'note2.MD',
        'note10.md',
        'photo.png',
      ]);
    },
  );

  test(
    'opening and closing a folder preserves real files and restores root',
    () async {
      SharedPreferences.setMockInitialValues({});
      final root = await Directory.systemTemp.createTemp('marker-folder-');
      addTearDown(() => root.delete(recursive: true));
      final file = File(p.join(root.path, '中文.md'));
      await file.writeAsString('# original');
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(folderRootProvider.future);
      await container.read(folderRootProvider.notifier).open(root.path);
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      expect(await restored.read(folderRootProvider.future), root.path);
      await restored.read(folderRootProvider.notifier).close();
      expect(await file.readAsString(), '# original');
      expect(
        (await SharedPreferences.getInstance()).getString(
          'folderWorkspaceRoot',
        ),
        isNull,
      );
    },
  );

  test(
    'unavailable restored folder is retained for explicit reconnect',
    () async {
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceRoot': '/missing/marker',
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        await container.read(folderRootProvider.future),
        '/missing/marker',
      );
      await expectLater(
        readFolderEntries('/missing/marker'),
        throwsA(isA<FileSystemException>()),
      );
    },
  );
}
