import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/providers/workspace_provider.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class _LockedFolder extends FolderRoot {
  bool allowed = false;
  final attempts = <String>[];
  @override
  Future<void> open(String path, {bool internal = false}) async {
    attempts.add(path);
    if (!allowed) throw FileSystemException('Permission denied', path);
    await super.open(path, internal: internal);
  }
}

void main() {
  for (final operation in ['grant', 'cancel', 'open']) {
    final cancel = operation == 'cancel';
    final choose = operation == 'open';
    testWidgets(
      'workspace authorization $operation keeps the requested path',
      (tester) async {
        final temporary = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('marker-workspace-grant-'),
        ))!;
        addTearDown(() => temporary.delete(recursive: true));
        final requested = p.join(temporary.path, 'Marker Examples');
        final previous = p.join(temporary.path, 'previous');
        final document = p.join(requested, 'note.md');
        await tester.runAsync(() async {
          await Directory(requested).create();
          await Directory(previous).create();
          await File(document).writeAsString('# Note');
        });
        SharedPreferences.setMockInitialValues({
          'folderWorkspaceRoot': previous,
          'workspaceV1': jsonEncode({
            'activeId': 'note',
            'documents': [
              {
                'id': 'note',
                'path': document,
                'text': '# Note',
                'saved': '# Note',
              },
            ],
          }),
        });
        desktopWindow = true;
        addTearDown(() => desktopWindow = false);
        for (final name in [
          'window_manager',
          'marker/appearance',
          'marker/files',
        ]) {
          final channel = MethodChannel(name);
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            (call) async => name == 'marker/files' ? <String>[] : null,
          );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockMethodCallHandler(channel, null),
          );
        }
        final locked = _LockedFolder()..allowed = choose;
        final calls = <MethodCall>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          ResourcePlatform.channel,
          (call) async {
            calls.add(call);
            if (call.method == 'openDirectory') return null;
            if (!cancel) locked.allowed = true;
            // Authorization may cover a parent; a picker returns its selection.
            return cancel
                ? null
                : choose
                ? requested
                : temporary.path;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            ResourcePlatform.channel,
            null,
          ),
        );
        await tester.binding.setSurfaceSize(const Size(1100, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final container = ProviderContainer(
          overrides: [
            folderRootProvider.overrideWith(() => locked),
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
          for (var i = 0; i < 50; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
            await tester.pump(const Duration(milliseconds: 30));
          }
          await tester.pumpAndSettle();
        }

        await frames();
        await tester.tap(find.byKey(const Key('sidebar-open-documents-tab')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('document-more-note')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('context-menu-entry-workspace')));
        await frames();
        expect(
          container.read(folderRootProvider).asData?.value,
          cancel ? previous : requested,
        );
        expect(container.read(workspaceProvider).activeId, 'note');
        if (choose) {
          expect(calls, isEmpty);
          await tester.tap(find.byKey(const Key('workspace-root-menu')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('context-menu-entry-choose')),
            findsNothing,
          );
          await tester.tap(
            find.byKey(const Key('context-menu-entry-openDirectory')),
          );
          await frames();
          expect(calls, hasLength(1));
          expect(calls.single.method, 'openDirectory');
          expect(calls.single.arguments, requested);
          expect(locked.attempts, [requested]);
          expect(container.read(folderRootProvider).asData?.value, requested);
        } else {
          expect(calls, hasLength(1));
          expect((calls.single.arguments as Map)['path'], requested);
          expect(
            locked.attempts,
            cancel ? [requested] : [requested, requested],
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      variant: TargetPlatformVariant({TargetPlatform.macOS}),
    );
  }
}
