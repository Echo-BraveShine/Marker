part of 'folder_transaction.dart';

extension _FolderCommit on FolderTransaction {
  Future<void> _renameEntity(String from, String to) async {
    final type = await FileSystemEntity.type(from, followLinks: false);
    if (type == FileSystemEntityType.directory) {
      await Directory(from).rename(to);
    } else if (type == FileSystemEntityType.file) {
      await File(from).rename(to);
    } else {
      throw ResourceConflict();
    }
  }

  Future<void> _relocate(
    DocumentResourceService resources, {
    ResourceCancellation? cancellation,
  }) async {
    cancellation?.check();
    if (target == null) throw StateError('Missing relocation target');
    await _validate();
    cancellation?.check();
    await FolderOperations(root).checkedDirectory(p.dirname(target!));
    final staging = await Directory(
      p.dirname(source),
    ).createTemp('.marker-move-');
    final locations = {for (final key in moves.keys) key: key};
    final changed = {...updated, ...extraUpdated};
    final baseline = {...originals, ...extraOriginals};
    final applied = <String>[];
    var rollbackFailed = false;
    try {
      var index = 0;
      for (final move in moves.entries) {
        if (move.key == move.value) continue;
        final stage = p.join(staging.path, '${index++}');
        await _renameEntity(move.key, stage);
        locations[move.key] = stage;
      }
      for (final move in moves.entries) {
        if (move.key == move.value) continue;
        if (await FileSystemEntity.type(move.value, followLinks: false) !=
            FileSystemEntityType.notFound) {
          throw const ResourceFailure.localized(
            AppMessage.aFileWithThisNameAlreadyExists,
          );
        }
        await _renameEntity(locations[move.key]!, move.value);
        locations[move.key] = move.value;
      }
      for (final entry in changed.entries) {
        cancellation?.check();
        applied.add(entry.key);
        await resources.updateExistingDocument(
          File(mapped(entry.key)),
          entry.value,
          baseline[entry.key]!,
        );
      }
      await _validatePublished();
    } catch (_) {
      for (final key in applied.reversed) {
        try {
          final file = File(mapped(key));
          if (await file.readAsString() == baseline[key]) continue;
          await resources.updateExistingDocument(
            file,
            baseline[key]!,
            changed[key]!,
          );
        } catch (_) {
          rollbackFailed = true;
        }
      }
      for (final move in moves.entries.toList().reversed) {
        final location = locations[move.key]!;
        if (location == move.key) continue;
        try {
          if (await FileSystemEntity.type(move.key, followLinks: false) !=
              FileSystemEntityType.notFound) {
            throw ResourceConflict();
          }
          await _renameEntity(location, move.key);
          locations[move.key] = move.key;
        } catch (_) {
          rollbackFailed = true;
        }
      }
      if (rollbackFailed) {
        final remaining = locations.entries
            .where((entry) => entry.key != entry.value)
            .map((entry) => entry.value)
            .toList();
        throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
          'p0': remaining.isEmpty ? p.dirname(source) : remaining.join('\n'),
        });
      }
      rethrow;
    } finally {
      if (await staging.exists() && await staging.list().isEmpty) {
        await staging.delete();
      }
    }
  }

  Future<void> _delete(
    Future<void> Function(String) trash, {
    ResourceCancellation? cancellation,
  }) async {
    cancellation?.check();
    if (target != null || documentMode) {
      throw StateError('Expected directory deletion plan');
    }
    await _validate();
    final staging = await Directory(
      p.dirname(source),
    ).createTemp('.marker-delete-');
    final stagedSource = p.join(staging.path, p.basename(source));
    var moved = false;
    try {
      await Directory(source).rename(stagedSource);
      moved = true;
      cancellation?.check();
      await trash(stagedSource);
    } catch (_) {
      if (moved && await Directory(stagedSource).exists()) {
        if (await FileSystemEntity.type(source, followLinks: false) !=
            FileSystemEntityType.notFound) {
          throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
            'p0': stagedSource,
          });
        }
        try {
          await Directory(stagedSource).rename(source);
        } catch (_) {
          throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
            'p0': stagedSource,
          });
        }
      }
      rethrow;
    } finally {
      if (await staging.exists() && await staging.list().isEmpty) {
        await staging.delete();
      }
    }
  }
}
