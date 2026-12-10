import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/src/documents/document_lifecycle.dart';
import 'package:marker/src/providers/workspace_provider.dart';

void main() {
  late ProviderContainer container;
  late WorkspaceNotifier workspace;
  late DocumentLifecycle lifecycle;
  var loads = 0, snapshots = 0, persists = 0, flushes = 0;
  var alive = true;
  Future<String> Function(String) reader = (_) async => 'disk';
  void snapshot() => snapshots++;
  void load() => loads++;
  Future<void> persist() async => persists++;
  Future<void> open() => lifecycle.open(
    '/note.md',
    snapshot: snapshot,
    loadActive: load,
    persist: persist,
    canContinue: () => alive,
  );
  Future<bool> close({
    bool delete = false,
    Future<bool> Function(OpenDocument)? confirm,
    Future<bool> Function(String)? confirmDelete,
    Future<void> Function(String)? trash,
  }) => lifecycle.close(
    workspace.active!.id,
    delete: delete,
    snapshot: snapshot,
    loadActive: load,
    confirm: confirm ?? (_) async => true,
    confirmDelete: confirmDelete ?? (_) async => true,
    trash: trash ?? (_) async {},
    persist: persist,
    canContinue: () => alive,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    container = ProviderContainer();
    workspace = container.read(workspaceProvider.notifier);
    loads = snapshots = persists = flushes = 0;
    alive = true;
    reader = (_) async => 'disk';
    lifecycle = DocumentLifecycle(
      workspace: workspace,
      current: () => container.read(workspaceProvider),
      flush: () async {
        flushes++;
      },
      readText: (path) => reader(path),
    );
  });
  tearDown(() => container.dispose());

  test('read failure leaves the active buffer and list untouched', () async {
    workspace.add(text: 'unsaved', saved: '');
    final before = container.read(workspaceProvider);
    reader = (_) async => throw const FileSystemException('denied');
    await expectLater(open(), throwsA(isA<FileSystemException>()));
    expect(container.read(workspaceProvider), same(before));
    expect((snapshots, loads, persists), (0, 0, 0));
  });
  test('leaving during an open prevents late list changes', () async {
    final gate = Completer<String>();
    reader = (_) => gate.future;
    final pending = open();
    alive = false;
    gate.complete('disk');
    await pending;
    expect(container.read(workspaceProvider).documents, isEmpty);
    expect(loads, 0);
  });
  test('overlapping opens create only one tab for the same file', () async {
    final gate = Completer<String>();
    reader = (_) => gate.future;
    final first = open(), second = open();
    gate.complete('disk');
    await Future.wait([first, second]);
    expect(container.read(workspaceProvider).documents, hasLength(1));
    expect((loads, persists), (1, 1));
  });
  test(
    'switch snapshots before loading and flushes the previous draft',
    () async {
      workspace.add(text: 'one', saved: '');
      final first = workspace.active!.id;
      workspace.add(text: 'two', saved: '');
      await lifecycle.select(
        first,
        snapshot: snapshot,
        loadActive: load,
        canContinue: () => alive,
      );
      expect(workspace.active!.id, first);
      expect((snapshots, loads, flushes), (1, 1, 1));
    },
  );
  test('cancelled close retains the dirty tab', () async {
    workspace.add(text: 'draft', saved: '');
    expect(await close(confirm: (_) async => false), isFalse);
    expect(workspace.active!.text, 'draft');
    expect(persists, 0);
  });
  test('failed trash never removes the tab or persists a deletion', () async {
    workspace.add(text: 'draft', saved: '', path: '/note.md');
    await expectLater(
      close(
        delete: true,
        trash: (_) async {
          throw const FileSystemException('permission denied');
        },
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(workspace.active!.path, '/note.md');
    expect((loads, persists), (0, 0));
  });
  test('changed document during confirmation cannot be deleted', () async {
    workspace.add(text: 'draft', saved: '', path: '/note.md');
    var trashed = false;
    expect(
      await close(
        delete: true,
        confirmDelete: (_) async {
          workspace.snapshot('new edit', '', '/note.md');
          return true;
        },
        trash: (_) async {
          trashed = true;
        },
      ),
      isFalse,
    );
    expect(trashed, isFalse);
    expect(workspace.active!.text, 'new edit');
  });
  test('successful close loads the remaining document and persists', () async {
    workspace.add(text: 'one', saved: 'one');
    workspace.add(text: 'two', saved: 'two');
    expect(await close(), isTrue);
    expect(workspace.active!.text, 'one');
    expect((loads, persists), (1, 1));
  });

  test(
    'leaving while awaiting deletion confirmation never touches disk',
    () async {
      workspace.add(text: 'saved', saved: 'saved', path: '/note.md');
      var trashed = false;
      expect(
        await close(
          delete: true,
          confirmDelete: (_) async {
            alive = false;
            return true;
          },
          trash: (_) async {
            trashed = true;
          },
        ),
        isFalse,
      );
      expect(trashed, isFalse);
      expect(workspace.active!.path, '/note.md');
    },
  );
  test(
    'saving during confirmation allows close when only the baseline changes',
    () async {
      workspace.add(text: 'draft', saved: '', path: '/note.md');
      expect(
        await close(
          confirm: (document) async {
            workspace.acknowledgeSaved(
              document.id,
              document.path!,
              document.text,
            );
            return true;
          },
        ),
        isTrue,
      );
      expect(container.read(workspaceProvider).documents, isEmpty);
    },
  );
}
