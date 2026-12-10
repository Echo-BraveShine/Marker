import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/documents/workspace_disk_service.dart';
import 'package:marker/src/providers/workspace_provider.dart';

class DelayedDisk extends WorkspaceDiskService {
  final started = Completer<void>();
  final result = Completer<String>();
  @override
  Future<bool> isDeleted(String path) async => true;
  @override
  Future<String> detachImages(String text, String path) {
    started.complete();
    return result.future;
  }
}

void main() {
  test(
    'edits during disk rebasing are not replaced by stale results',
    () async {
      final disk = DelayedDisk();
      final container = ProviderContainer(
        overrides: [workspaceDiskServiceProvider.overrideWithValue(disk)],
      );
      addTearDown(container.dispose);
      final workspace = container.read(workspaceProvider.notifier);
      workspace.add(text: 'draft', saved: 'saved', path: '/note.md');
      final pending = workspace.syncDeletedFiles();
      await disk.started.future;
      workspace.snapshot('newer edit', 'saved', '/note.md');
      disk.result.complete('stale rebased content');
      expect(await pending, isFalse);
      expect(workspace.active!.text, 'newer edit');
      expect(workspace.active!.path, '/note.md');
    },
  );
}
