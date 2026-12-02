import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/src/providers/workspace_provider.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'documents preserve independent drafts and restore last selection',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final workspace = container.read(workspaceProvider.notifier);
      final directory = await Directory.systemTemp.createTemp(
        'marker-workspace-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final documentPath = '${directory.path}${Platform.pathSeparator}中文 文档.md';
      await File(documentPath).writeAsString('one');
      workspace.add(text: 'one', saved: 'one', path: documentPath);
      final first = workspace.active!.id;
      workspace.snapshot('modified one', 'one', documentPath);
      workspace.add(text: 'two', saved: 'two');
      final second = workspace.active!.id;
      workspace.select(first);
      expect(workspace.active!.text, 'modified one');
      await workspace.persist();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      final reader = restored.read(workspaceProvider.notifier);
      expect(await reader.restore(), isTrue);
      expect(reader.active!.id, first);
      expect(reader.active!.text, 'modified one');
      expect(reader.active!.path, documentPath);
      reader.remove(first);
      expect(reader.active!.id, second);
      reader.remove(second);
      expect(restored.read(workspaceProvider).documents, isEmpty);
      await reader.persist();
      final empty = ProviderContainer();
      addTearDown(empty.dispose);
      expect(await empty.read(workspaceProvider.notifier).restore(), isTrue);
      expect(empty.read(workspaceProvider).documents, isEmpty);
    },
  );
  test(
    'external deletions remove clean tabs and detach dirty drafts',
    () async {
      final directory = await Directory.systemTemp.createTemp('marker-delete-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/deleted.md');
      await file.writeAsString('saved');
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final workspace = container.read(workspaceProvider.notifier);
      workspace.add(text: 'saved', saved: 'saved', path: file.path);
      await file.delete();
      expect(await workspace.syncDeletedFiles(), isTrue);
      expect(container.read(workspaceProvider).documents, isEmpty);
      workspace.add(
        text: '![image](old.assets/a.png)',
        saved: 'saved',
        path: file.path,
      );
      final id = workspace.active!.id;
      expect(await workspace.syncDeletedFiles(), isTrue);
      expect(workspace.active!.id, id);
      expect(workspace.active!.path, isNull);
      expect(workspace.active!.dirty, isTrue);
      expect(workspace.active!.text, contains('file:'));
      expect(workspace.active!.text, contains('old.assets/a.png'));
      expect(await file.exists(), isFalse);
      await workspace.persist();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(workspaceProvider.notifier).restore();
      expect(restored.read(workspaceProvider).documents.single.path, isNull);
    },
  );

  test(
    'restart drops deleted clean documents instead of reviving cached text',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'marker-deleted-restore-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/deleted.md');
      await file.writeAsString('saved');
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final workspace = container.read(workspaceProvider.notifier);
      workspace.add(text: 'saved', saved: 'saved', path: file.path);
      await workspace.persist();
      await file.delete();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(workspaceProvider.notifier).restore();
      expect(restored.read(workspaceProvider).documents, isEmpty);
      expect(await file.exists(), isFalse);
    },
  );

  test(
    'recent content edits sort first, selection alone preserves order',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(workspaceProvider.notifier);
      notifier.add(text: 'older', saved: 'older');
      final first = notifier.active!.id;
      notifier.add(text: 'newer', saved: 'newer');
      final second = notifier.active!.id;
      notifier.select(first);
      expect(container.read(workspaceProvider).documents.first.id, second);
      notifier.snapshot('edited older', 'older', null);
      expect(container.read(workspaceProvider).documents.first.id, first);
      notifier.select(second);
      notifier.snapshot('newer', 'newer', null);
      expect(container.read(workspaceProvider).documents.first.id, first);
      await notifier.persist();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(workspaceProvider.notifier).restore();
      expect(restored.read(workspaceProvider).documents.first.id, first);
      expect(restored.read(workspaceProvider).activeId, second);
    },
  );
  test('unchanged snapshots and repeated selection do not replace state', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(workspaceProvider.notifier);
    notifier.add(text: 'same', saved: 'same');
    final before = container.read(workspaceProvider);
    notifier.snapshot('same', 'same', null);
    notifier.select(before.activeId!);
    expect(identical(container.read(workspaceProvider), before), isTrue);
  });
  test(
    'rapid additions preserve distinct documents and independent edits',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(workspaceProvider.notifier);
      final ids = <String>[];
      for (var i = 0; i < 200; i++) {
        notifier.add(text: 'document $i', saved: '');
        ids.add(notifier.active!.id);
      }
      expect(ids.toSet(), hasLength(ids.length));
      notifier.select(ids.first);
      notifier.snapshot('edited first', '', null);
      await notifier.persist();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(workspaceProvider.notifier).restore();
      final documents = restored.read(workspaceProvider).documents;
      expect(documents, hasLength(ids.length));
      expect(
        documents.firstWhere((d) => d.id == ids.first).text,
        'edited first',
      );
      for (var i = 1; i < ids.length; i++) {
        expect(documents.firstWhere((d) => d.id == ids[i]).text, 'document $i');
      }
    },
  );
  test(
    'large background persistence keeps text and latest selection',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(workspaceProvider.notifier);
      final large = '长文档🌿' * 40000;
      notifier.add(text: large, saved: '');
      final first = notifier.active!.id;
      final earlier = notifier.persist();
      notifier.add(text: 'second', saved: '');
      final second = notifier.active!.id;
      await notifier.persist();
      await earlier;
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(workspaceProvider.notifier).restore();
      expect(restored.read(workspaceProvider).activeId, second);
      expect(
        restored
            .read(workspaceProvider)
            .documents
            .firstWhere((d) => d.id == first)
            .text,
        large,
      );
    },
  );
}
