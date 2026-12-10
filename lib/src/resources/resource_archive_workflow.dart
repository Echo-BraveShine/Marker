import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import '../folders/folder_links.dart';
import '../folders/document_workspace.dart';
import '../l10n/message_catalog.dart';
import 'resource_models.dart';
import 'resource_asset_store.dart';
import 'resource_transfer_port.dart';

class ResourceArchiveWorkflow {
  const ResourceArchiveWorkflow({
    required this.operations,
    required this.resourceDirectory,
    required this.atomicWrite,
  });
  final ResourceArchivePort operations;
  final Future<Directory> Function(String) resourceDirectory;
  final Future<void> Function(File, String) atomicWrite;

  /// ZIP export of a workspace carries attachments as well as inline images.
  Future<List<ResourceIssue>> _completeWorkspaceArchive({
    required String text,
    required String sourcePath,
    required String targetPath,
    required ResourceCancellation token,
    required bool allowIncomplete,
  }) async {
    final oldAssets = await resourceDirectory(targetPath);
    await ResourceAssetStore.plainDirectory(oldAssets);
    await oldAssets.create();
    final old = await ResourceAssetStore.readManifest(oldAssets);
    final files = Map<String, dynamic>.from(old?['files'] as Map? ?? {});
    final byHash = <String, String>{};
    for (final entry in files.entries) {
      if (p.basename(entry.key) != entry.key || entry.value is! Map) continue;
      final digest = entry.value['sha256'];
      final file = File(p.join(oldAssets.path, entry.key));
      if (digest is String &&
          await file.exists() &&
          await ResourceAssetStore.digest(file) == digest) {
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
        final digest = await ResourceAssetStore.digest(File(path));
        var destination = byHash[digest];
        if (destination == null) {
          final file = await ResourceAssetStore.uniqueFile(
            oldAssets,
            ResourceAssetStore.safeName(p.basename(path)),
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
          if (await ResourceAssetStore.digest(file) != digest ||
              await ResourceAssetStore.digest(File(path)) != digest) {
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
      File(p.join(oldAssets.path, resourceManifestName)),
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

  Future<List<ResourceIssue>> package({
    required String text,
    required String sourcePath,
    required String zipPath,
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) async {
    final stage = await Directory.systemTemp.createTemp('marker-package-');
    final temporaryZip =
        '${p.absolute(zipPath)}.marker-${ResourceAssetStore.token()}.tmp';
    try {
      final root = Directory(
        p.join(
          stage.path,
          ResourceAssetStore.safeName(ResourceAssetStore.stem(sourcePath)),
        ),
      );
      await root.create();
      final collected = await operations.saveCopy(
        text: text,
        sourcePath: sourcePath,
        targetPath: p.join(root.path, p.basename(sourcePath)),
        downloadRemote: downloadRemote,
        allowIncomplete: allowIncomplete,
        cancellation: cancellation,
        onProgress: onProgress,
      );
      final extraIssues = await DocumentWorkspace.isManaged(sourcePath)
          ? await _completeWorkspaceArchive(
              text: text,
              sourcePath: sourcePath,
              targetPath: p.join(root.path, p.basename(sourcePath)),
              token: cancellation ?? ResourceCancellation(),
              allowIncomplete: allowIncomplete,
            )
          : <ResourceIssue>[];
      // Management records are portable but no unrelated/unused images are copied.
      cancellation?.check();
      await _resourceZip(stage.path, temporaryZip);
      cancellation?.check();
      if (await FileSystemEntity.type(zipPath, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const ResourceFailure.localized(
          AppMessage.cannotOverwriteASymbolicLink,
        );
      }
      await File(temporaryZip).rename(zipPath);
      return [...collected.issues, ...extraIssues];
    } finally {
      if (await File(temporaryZip).exists()) await File(temporaryZip).delete();
      if (await stage.exists()) await stage.delete(recursive: true);
    }
  }
}

Future<void> _resourceZip(String directory, String destination) =>
    Isolate.run(() async {
      await ZipFileEncoder().zipDirectory(
        Directory(directory),
        filename: destination,
        followLinks: false,
      );
    });
