import 'dart:io';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_models.dart';
import 'resource_asset_store.dart';
import 'resource_paths.dart';
import 'resource_references.dart';
import 'resource_transfer_port.dart';

/// Stages resources and publishes Markdown last, rolling back only newly imported files.
class ResourceCopyWorkflow {
  const ResourceCopyWorkflow(this.operations);
  final ResourceCopyPort operations;

  /// Stages a standalone copy. The destination document is published last.
  Future<ResourceResult> saveCopy({
    required String text,
    required String sourcePath,
    required String targetPath,
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) async {
    final destinationFile = File(targetPath);
    final targetType = await FileSystemEntity.type(
      targetPath,
      followLinks: false,
    );
    if (targetType == FileSystemEntityType.link) {
      throw const ResourceFailure.localized(
        AppMessage.cannotOverwriteASymbolicLink2,
      );
    }
    final originalTarget = targetType == FileSystemEntityType.notFound
        ? null
        : await destinationFile.readAsString();
    final token = cancellation ?? ResourceCancellation();
    final inventory = await operations.scan(text, sourcePath);
    if (!allowIncomplete &&
        (inventory.unresolved.isNotEmpty || inventory.unsupported.isNotEmpty)) {
      throw const ResourceFailure.localized(
        AppMessage.resolveImagesBeforeExport,
      );
    }
    final stage = await Directory(
      p.dirname(targetPath),
    ).createTemp('.marker-copy-');
    try {
      // Resolve original local references before collecting into the new folder.
      final refs = await parseResourceReferencesAsync(text);
      final absolute = <String, String>{};
      for (final image in refs.images) {
        try {
          final uri = resolveResourceUri(image.source, sourcePath);
          if (uri.scheme == 'file') absolute[image.source] = uri.toString();
        } catch (_) {}
      }
      final stagedPath = p.join(stage.path, p.basename(targetPath));
      final collected = await operations.collect(
        text: refs.rewrite(text, absolute),
        documentPath: stagedPath,
        downloadRemote: downloadRemote,
        cancellation: token,
        onProgress: onProgress,
      );
      if (collected.issues.isNotEmpty && !allowIncomplete) {
        throw ResourceIncomplete(collected.issues);
      }
      token.check();
      var newText = collected.text;
      final stagedAssets = await operations.resourceDirectory(stagedPath);
      final publishedImages = <ManagedImage>[];
      if (await stagedAssets.exists()) {
        // Never merge/overwrite an unrelated destination resource directory.
        final destination = Directory(p.join(p.dirname(targetPath), 'assets'));
        final exists =
            await FileSystemEntity.type(destination.path, followLinks: false) !=
            FileSystemEntityType.notFound;
        if (exists) {
          await ResourceAssetStore.plainDirectory(destination);
          final record = await ResourceAssetStore.readManifest(destination);
          if (record?['owner'] != p.basename(targetPath)) {
            throw const ResourceFailure.localized(
              AppMessage.theResourceDirectoryIsNotARegularDirectory,
            );
          }
        }
        final map = <String, String>{};
        for (final image in (await parseResourceReferencesAsync(
          newText,
        )).images) {
          final uri = resolveResourceUri(image.source, stagedPath);
          if (uri.scheme == 'file' &&
              p.isWithin(stagedAssets.path, File.fromUri(uri).path)) {
            final stagedFile = File.fromUri(uri);
            if (exists) {
              try {
                final imported = await operations.importImage(
                  targetPath,
                  ResourceInput(
                    name: p.basename(stagedFile.path),
                    path: stagedFile.path,
                  ),
                );
                publishedImages.add(imported);
                map[image.source] = imported.reference;
              } catch (_) {
                await operations.rollbackImports(targetPath, publishedImages);
                rethrow;
              }
            } else {
              map[image.source] = resourceReference(
                p.join(destination.path, p.basename(stagedFile.path)),
                targetPath,
              );
            }
          }
        }
        newText = (await parseResourceReferencesAsync(
          newText,
        )).rewrite(newText, map);
        if (!exists) {
          await stagedAssets.rename(destination.path);
          publishedImages.addAll([
            for (final image in collected.images)
              ManagedImage(
                p.join(destination.path, image.name),
                resourceReference(
                  p.join(destination.path, image.name),
                  targetPath,
                ),
                image.name,
                image.created,
              ),
          ]);
        }
      }
      try {
        token.check();
        if (originalTarget != null) {
          await operations.updateExistingDocument(
            destinationFile,
            newText,
            originalTarget,
          );
        } else {
          if (await FileSystemEntity.type(targetPath, followLinks: false) !=
              FileSystemEntityType.notFound) {
            throw ResourceConflict();
          }
          await operations.atomicWrite(destinationFile, newText);
        }
      } catch (_) {
        await operations.rollbackImports(targetPath, publishedImages);
        rethrow;
      }
      return ResourceResult(newText, publishedImages, collected.issues);
    } finally {
      if (await stage.exists()) await stage.delete(recursive: true);
    }
  }
}
