import 'dart:io';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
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

class _DeferredWrites extends DocumentResourceService {
  final release = Completer<void>();
  bool started = false;
  @override
  Future<void> updateExistingDocument(
    File file,
    String text,
    String expected,
  ) async {
    started = true;
    await release.future;
    await super.updateExistingDocument(file, text, expected);
  }
}

Future<void> waitFor(
  WidgetTester tester,
  bool Function() ready, {
  required String description,
  String Function()? diagnostics,
}) async {
  final elapsed = Stopwatch()..start();
  while (!ready() && elapsed.elapsed < const Duration(seconds: 20)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(ready(), isTrue, reason: '$description; ${diagnostics?.call() ?? ""}');
  await tester.pumpAndSettle();
}

Future<void> until(WidgetTester tester, Finder finder) => waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  description: 'Waiting for $finder',
);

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
          p.join(notes, 'assets', 'photo.png'),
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
      final delayed = defaultTargetPlatform == TargetPlatform.linux
          ? _DeferredWrites()
          : null;
      addTearDown(() {
        if (delayed != null && !delayed.release.isCompleted) {
          delayed.release.complete();
        }
      });
      final container = ProviderContainer(
        overrides: [
          resourcePlatformProvider.overrideWithValue(_Trash()),
          if (delayed != null)
            resourceServiceProvider.overrideWithValue(delayed),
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
      await waitFor(
        tester,
        () =>
            container.read(workspaceProvider.notifier).active?.path == index &&
            !container.read(editorProvider).busy,
        description: 'Index document opened',
      );
      await tester.tap(find.byKey(ValueKey('workspace-entry:$notes')));
      await until(
        tester,
        find.byKey(ValueKey('workspace-entry:${p.join(notes, 'a.md')}')),
      );
      await tester.tap(
        find.byKey(ValueKey('workspace-entry:${p.join(notes, 'a.md')}')),
      );
      await waitFor(
        tester,
        () =>
            container.read(workspaceProvider.notifier).active?.path ==
                p.join(notes, 'a.md') &&
            !container.read(editorProvider).busy,
        description: 'Source document opened',
      );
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
      if (delayed != null) {
        await waitFor(
          tester,
          () => delayed.started,
          description: 'Rename reached deferred disk write',
        );
        expect(
          container.read(workspaceProvider.notifier).active?.path,
          p.join(notes, 'a.md'),
        );
        delayed.release.complete();
      }
      final renamed = p.join(notes, 'renamed.md');
      await waitFor(
        tester,
        () =>
            container
                .read(workspaceProvider)
                .documents
                .any((d) => d.id == movedId && d.path == renamed) &&
            !container.read(resourceUiProvider).busy &&
            !container.read(editorProvider).busy,
        description: 'Rename and persistence completed',
        diagnostics: () =>
            '${container.read(workspaceProvider).documents.map((d) => d.path).toList()}; '
            '${container.read(resourceUiProvider)}; '
            '${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).whereType<String>().join(" | ")}',
      );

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
          () => File(p.join(notes, 'assets', 'photo.png')).readAsString(),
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
