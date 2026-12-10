import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_asset_store.dart';
import 'resource_models.dart';
import 'resource_paths.dart';
import 'resource_references.dart';

class ResourceRenameWorkflow {
  const ResourceRenameWorkflow(this.atomicWrite);
  final Future<void> Function(File, String) atomicWrite;
  Future<String> renameDocument({
    required String sourcePath,
    required String targetPath,
    required String text,
  }) async {
    if (p.dirname(p.absolute(sourcePath)) !=
        p.dirname(p.absolute(targetPath))) {
      throw const ResourceFailure.localized(
        AppMessage.useSaveAsToMoveTheDocumentToAnotherFolder,
      );
    }
    if (sourcePath == targetPath) return text;
    if (await FileSystemEntity.type(targetPath, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const ResourceFailure.localized(
        AppMessage.aFileWithThisNameAlreadyExists,
      );
    }
    if (await FileSystemEntity.type(sourcePath, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const ResourceFailure.localized(
        AppMessage.theSourceDocumentIsUnavailable,
      );
    }
    final parent = p.dirname(p.absolute(sourcePath));
    final conventional = p.join(parent, 'assets');
    final owned = <({Directory directory, Map<String, dynamic>? manifest})>[];
    await for (final entity in Directory(parent).list(followLinks: false)) {
      if (entity is! Directory) continue;
      final record = await ResourceAssetStore.readManifest(entity);
      if (record?['owner'] == p.basename(sourcePath) ||
          (p.equals(entity.path, conventional) &&
              record == null &&
              !await File(
                p.join(entity.path, resourceManifestName),
              ).exists())) {
        owned.add((directory: entity, manifest: record));
      }
    }
    owned.sort((a, b) {
      if (p.equals(a.directory.path, conventional)) return -1;
      if (p.equals(b.directory.path, conventional)) return 1;
      return a.directory.path.compareTo(b.directory.path);
    });
    final moves =
        <
          ({Directory source, Directory target, Map<String, dynamic>? manifest})
        >[];
    if (owned.length > 1) {
      throw const ResourceFailure.localized(
        AppMessage.theResourceDirectoryIsNotARegularDirectory,
      );
    }
    for (var i = 0; i < owned.length; i++) {
      final destination = Directory(p.join(parent, 'assets'));
      if (!p.equals(owned[i].directory.path, destination.path) &&
          await FileSystemEntity.type(destination.path, followLinks: false) !=
              FileSystemEntityType.notFound) {
        throw const ResourceFailure.localized(
          AppMessage.anAssetFolderWithTheNewNameAlreadyExistsNothingWasRenamed,
        );
      }
      moves.add((
        source: owned[i].directory,
        target: destination,
        manifest: owned[i].manifest,
      ));
    }
    final references = await parseResourceReferencesAsync(text);
    final replacements = <String, String>{};
    for (final image in references.images) {
      final uri = resolveResourceUri(image.source, sourcePath);
      if (uri.scheme != 'file') continue;
      final imagePath = p.absolute(File.fromUri(uri).path);
      for (final move in moves) {
        if (p.isWithin(move.source.absolute.path, imagePath)) {
          replacements[image.source] = resourceReference(
            p.join(
              move.target.path,
              p.relative(imagePath, from: move.source.absolute.path),
            ),
            targetPath,
          );
          break;
        }
      }
    }
    final updated = references.rewrite(text, replacements);
    final moved = <int>[];
    var published = false;
    try {
      for (var i = 0; i < moves.length; i++) {
        final move = moves[i];
        if (!p.equals(move.source.path, move.target.path)) {
          await move.source.rename(move.target.path);
        }
        moved.add(i);
        if (move.manifest != null) {
          await atomicWrite(
            File(p.join(move.target.path, resourceManifestName)),
            jsonEncode({...move.manifest!, 'owner': p.basename(targetPath)}),
          );
        }
      }
      await atomicWrite(File(targetPath), updated);
      published = true;
      await File(sourcePath).delete();
      return updated;
    } catch (_) {
      if (published &&
          await File(targetPath).exists() &&
          await File(targetPath).readAsString() == updated) {
        await File(targetPath).delete();
      }
      for (final index in moved.reversed) {
        final move = moves[index];
        if (move.manifest != null) {
          await atomicWrite(
            File(p.join(move.target.path, resourceManifestName)),
            jsonEncode(move.manifest),
          );
        }
        if (!p.equals(move.source.path, move.target.path)) {
          await move.target.rename(move.source.path);
        }
      }
      rethrow;
    }
  }
}
