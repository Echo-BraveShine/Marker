part of 'resource_service.dart';

extension _ResourceArchiveOperations on DocumentResourceService {
  /// ZIP export of a workspace carries attachments as well as inline images.
  Future<List<ResourceIssue>> _completeWorkspaceArchive({
    required String text,
    required String sourcePath,
    required String targetPath,
    required ResourceCancellation token,
    required bool allowIncomplete,
  }) async {
    final oldAssets = await resourceDirectory(targetPath);
    await _plainDirectory(oldAssets);
    await oldAssets.create();
    final old = await _readManifest(oldAssets);
    final files = Map<String, dynamic>.from(old?['files'] as Map? ?? {});
    final byHash = <String, String>{};
    for (final entry in files.entries) {
      if (p.basename(entry.key) != entry.key || entry.value is! Map) continue;
      final digest = entry.value['sha256'];
      final file = File(p.join(oldAssets.path, entry.key));
      if (digest is String &&
          await file.exists() &&
          await _digest(file) == digest) {
        byHash[digest] = file.path;
      }
    }
    final assets = p.join(p.dirname(targetPath), 'assets');
    final mappings = <String, String>{};
    final issues = <ResourceIssue>[];
    final seen = <String>{};
    var size = 0;
    for (final link in folderLinks(text)) {
      token.check();
      final path = folderLocalTarget(link.source, sourcePath);
      final projected = folderLocalTarget(link.source, targetPath);
      if (path == null || projected == null || !seen.add(path)) continue;
      if (p.equals(path, sourcePath)) {
        mappings[projected] = targetPath;
        continue;
      }
      if (['.md', '.markdown'].contains(p.extension(path).toLowerCase())) {
        continue;
      }
      try {
        final type = await FileSystemEntity.type(path);
        if (type == FileSystemEntityType.directory) continue;
        if (type != FileSystemEntityType.file) {
          throw FileSystemException('Resource not found', path);
        }
        final length = await File(path).length();
        size += length;
        if (length > 64 * 1024 * 1024 ||
            size > 256 * 1024 * 1024 ||
            seen.length > 1000) {
          throw const ResourceFailure.localized(AppMessage.folderTooLarge);
        }
        final digest = await _digest(File(path));
        var destination = byHash[digest];
        if (destination == null) {
          final file = await _uniqueFile(
            oldAssets,
            _safeName(p.basename(path)),
          );
          final sink = file.openWrite();
          try {
            await sink.addStream(
              File(path).openRead().map((chunk) {
                token.check();
                return chunk;
              }),
            );
          } finally {
            await sink.close();
          }
          if (await _digest(file) != digest ||
              await _digest(File(path)) != digest) {
            throw ResourceConflict();
          }
          destination = file.path;
          byHash[digest] = destination;
          files[p.basename(destination)] = {
            'sha256': digest,
            'size': length,
            'originalName': p.basename(path),
          };
        }
        mappings[projected] = p.join(assets, p.basename(destination));
      } on ResourceCancelled {
        rethrow;
      } catch (error) {
        final issue = ResourceIssue.localized(
          path,
          AppMessage.fileOperationFailedValue,
          {'p0': error.toString()},
        );
        if (!allowIncomplete) throw ResourceIncomplete([issue]);
        issues.add(issue);
      }
    }
    token.check();
    await atomicWrite(
      File(p.join(oldAssets.path, _manifestName)),
      jsonEncode({
        ...?old,
        'schema': 1,
        'owner': p.basename(targetPath),
        'createdDirectory': false,
        'files': files,
      }),
    );
    final current = await File(targetPath).readAsString();
    final updated = rewriteFolderLinks(
      current,
      targetPath,
      targetPath,
      (path) =>
          mappings[path] ??
          (p.isWithin(oldAssets.path, path)
              ? p.join(assets, p.relative(path, from: oldAssets.path))
              : path),
      relativeTargets: mappings.keys.toSet(),
    );
    if (!p.equals(oldAssets.path, assets)) {
      if (await FileSystemEntity.type(assets, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw ResourceConflict();
      }
      await oldAssets.rename(assets);
    }
    await atomicWrite(File(targetPath), updated);
    await atomicWrite(
      File(p.join(p.dirname(targetPath), DocumentWorkspace.markerName)),
      DocumentWorkspace.marker(targetPath),
    );
    return issues;
  }
}
