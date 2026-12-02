part of 'workspace_plan.dart';

extension _WorkspaceInPlace on WorkspacePlan {
  Future<void> _commitInPlace(
    DocumentResourceService resources,
    ResourceCancellation? token,
    Future<void> Function()? afterPublish,
  ) async {
    await validate(token);
    final stage = await Directory(directory).createTemp('.marker-workspace-');
    final stagedAssets = p.join(stage.path, 'assets');
    final copied = <WorkspaceFile>[];
    final changes = <({String path, String? old, String next})>[];
    final createdAssets = !await Directory(assets).exists();
    var recovery = false;
    Future<void> write(String path, String? old, String next) async {
      changes.add((path: path, old: old, next: next));
      if (old == null) {
        await File(path).create(exclusive: true);
        await File(path).writeAsString(next, flush: true);
      } else {
        await resources.updateExistingDocument(File(path), next, old);
      }
    }

    try {
      await _copyInto(stagedAssets, token);
      await validate(token);
      if (createdAssets) await Directory(assets).create();
      if (await FileSystemEntity.type(assets, followLinks: false) !=
          FileSystemEntityType.directory) {
        throw ResourceConflict();
      }
      for (final file in files.where((file) => file.copy)) {
        token?.check();
        final path = p.join(assets, file.name);
        if (await FileSystemEntity.type(path, followLinks: false) !=
            FileSystemEntityType.notFound) {
          throw ResourceConflict();
        }
        // Exclusive reservation prevents replacing a file created after preflight.
        await File(path).create(exclusive: true);
        copied.add(file);
        await File(p.join(stagedAssets, file.name)).rename(path);
      }
      await write(
        p.join(assets, DocumentWorkspace.manifestName),
        oldManifest,
        manifest,
      );
      await write(
        p.join(directory, DocumentWorkspace.markerName),
        oldMarker,
        marker,
      );
      token?.check();
      await write(source, original, text);
      await afterPublish?.call();
      token?.check();
    } catch (_) {
      for (final change in changes.reversed) {
        try {
          final current = await _optionalText(change.path);
          if (current == change.old) continue;
          if (current != change.next) throw ResourceConflict();
          if (change.old == null) {
            await File(change.path).delete();
          } else {
            await resources.updateExistingDocument(
              File(change.path),
              change.old!,
              change.next,
            );
          }
        } catch (_) {
          recovery = true;
        }
      }
      if (!recovery) {
        for (final file in copied.reversed) {
          try {
            final path = p.join(assets, file.name);
            if (await _workspaceDigest(path, null) != file.digest) {
              throw ResourceConflict();
            }
            await File(path).delete();
          } catch (_) {
            recovery = true;
          }
        }
      }
      if (createdAssets &&
          await Directory(assets).exists() &&
          await Directory(assets).list().isEmpty) {
        await Directory(assets).delete();
      }
      if (recovery) {
        throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
          'p0': directory,
        });
      }
      rethrow;
    } finally {
      if (await stage.exists()) await stage.delete(recursive: true);
    }
  }
}
