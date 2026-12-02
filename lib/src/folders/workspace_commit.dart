part of 'workspace_plan.dart';

extension _WorkspaceCommit on WorkspacePlan {
  Future<void> _copyInto(String location, ResourceCancellation? token) async {
    await Directory(location).create();
    for (final file in files.where((file) => file.copy)) {
      token?.check();
      final destination = File(p.join(location, file.name));
      await destination.create(exclusive: true);
      // Stream instead of holding all document resources in memory.
      final sink = destination.openWrite();
      try {
        await sink.addStream(
          File(file.source).openRead().map((chunk) {
            token?.check();
            return chunk;
          }),
        );
      } finally {
        await sink.close();
      }
      if (await _workspaceDigest(destination.path, token) != file.digest) {
        throw ResourceConflict();
      }
    }
  }

  Future<void> _commitNew(
    DocumentResourceService resources,
    ResourceCancellation? token,
    Future<void> Function()? afterPublish,
  ) async {
    await validate(token);
    final stage = await Directory(
      p.dirname(source),
    ).createTemp('.marker-workspace-');
    final ready = Directory(p.join(stage.path, 'ready'));
    final backup = File(p.join(stage.path, 'original.md'));
    var moved = false, published = false, recovery = false;
    try {
      await ready.create();
      await _copyInto(p.join(ready.path, 'assets'), token);
      await File(
        p.join(ready.path, p.basename(source)),
      ).writeAsString(text, flush: true);
      await File(
        p.join(ready.path, DocumentWorkspace.markerName),
      ).writeAsString(marker, flush: true);
      await File(
        p.join(ready.path, 'assets', DocumentWorkspace.manifestName),
      ).writeAsString(manifest, flush: true);
      await validate(token);
      await File(source).rename(backup.path);
      moved = true;
      // Check the renamed original too: never publish a stale document snapshot.
      if (await backup.readAsString() != original) throw ResourceConflict();
      token?.check();
      if (await FileSystemEntity.type(directory, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw ResourceConflict();
      }
      await ready.rename(directory);
      published = true;
      await afterPublish?.call();
      token?.check();
      await backup.delete();
      moved = false;
    } catch (_) {
      if (published) {
        try {
          if (!await _matchesPublished()) throw ResourceConflict();
          await Directory(directory).rename(ready.path);
          published = false;
        } catch (_) {
          recovery = true;
        }
      }
      if (moved) {
        try {
          if (await FileSystemEntity.type(source, followLinks: false) !=
              FileSystemEntityType.notFound) {
            throw ResourceConflict();
          }
          await backup.rename(source);
          moved = false;
        } catch (_) {
          recovery = true;
        }
      }
      if (recovery) {
        throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
          'p0': stage.path,
        });
      }
      rethrow;
    } finally {
      if (!recovery && await stage.exists()) {
        await stage.delete(recursive: true);
      }
    }
  }

  Future<bool> _matchesPublished() async {
    final expected = <String>{
      p.basename(source),
      DocumentWorkspace.markerName,
      'assets',
      p.join('assets', DocumentWorkspace.manifestName),
      for (final file in files) p.join('assets', file.name),
    };
    final entries = await Directory(
      directory,
    ).list(recursive: true, followLinks: false).toList();
    if (entries.length != expected.length ||
        entries.any(
          (entry) =>
              !expected.contains(p.relative(entry.path, from: directory)),
        )) {
      return false;
    }
    if (await File(target).readAsString() != text ||
        await File(
              p.join(directory, DocumentWorkspace.markerName),
            ).readAsString() !=
            marker ||
        await File(
              p.join(assets, DocumentWorkspace.manifestName),
            ).readAsString() !=
            manifest) {
      return false;
    }
    for (final file in files) {
      if (await FileSystemEntity.type(
                p.join(assets, file.name),
                followLinks: false,
              ) !=
              FileSystemEntityType.file ||
          await _workspaceDigest(p.join(assets, file.name), null) !=
              file.digest) {
        return false;
      }
    }
    return true;
  }
}
