import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'resource_asset_store.dart';
import 'resource_models.dart';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'resource_image_reader.dart';
import 'resource_paths.dart';

/// Image publication and ownership-checked rollback share the same write boundary.
class ResourceImageImporter {
  const ResourceImageImporter({
    required this.readImage,
    required this.resourceDirectory,
    required this.atomicWrite,
  });
  final Future<Uint8List> Function(ResourceInput) readImage;
  final Future<Directory> Function(String) resourceDirectory;
  final Future<void> Function(File, String) atomicWrite;
  Future<ManagedImage> importImage(
    String documentPath,
    ResourceInput input,
  ) async {
    final bytes = await readImage(input);
    final ext = ResourceImageReader.format(bytes);
    final directory = await resourceDirectory(documentPath);
    final existed = await directory.exists();
    await directory.create();
    final old = await ResourceAssetStore.readManifest(directory);
    final manifest =
        old ??
        {
          'schema': 1,
          'createdDirectory': !existed,
          'owner': p.basename(documentPath),
          'files': <String, dynamic>{},
        };
    final files = Map<String, dynamic>.from(manifest['files'] as Map);
    final digest = await _resourceBytesDigest(bytes);
    for (final entry in files.entries) {
      if (p.basename(entry.key) != entry.key ||
          entry.value is! Map ||
          entry.value['sha256'] != digest) {
        continue;
      }
      final candidate = File(p.join(directory.path, entry.key));
      if (await FileSystemEntity.type(candidate.path, followLinks: false) ==
              FileSystemEntityType.file &&
          await ResourceAssetStore.digest(candidate) == digest) {
        return ManagedImage(
          candidate.path,
          resourceReference(candidate.path, documentPath),
          entry.key,
          false,
        );
      }
    }
    final requested = ResourceAssetStore.safeName(input.name);
    final name = '${p.basenameWithoutExtension(requested)}$ext';
    File? created;
    try {
      final file = await ResourceAssetStore.uniqueFile(directory, name);
      created = file;
      await file.writeAsBytes(bytes, flush: true);
      files[p.basename(file.path)] = {
        'sha256': digest,
        'size': bytes.length,
        'originalName': input.name,
      };
      await atomicWrite(
        File(p.join(directory.path, resourceManifestName)),
        jsonEncode({...manifest, 'files': files}),
      );
      return ManagedImage(
        file.path,
        resourceReference(file.path, documentPath),
        p.basename(file.path),
        true,
      );
    } catch (_) {
      if (created != null && await created.exists()) await created.delete();
      if (!existed && await directory.list().isEmpty) await directory.delete();
      rethrow;
    }
  }

  Future<void> rollbackImports(
    String documentPath,
    Iterable<ManagedImage> images,
  ) async {
    for (final image
        in images.where((image) => image.created).toList().reversed) {
      final file = File(image.path);
      final record = await ResourceAssetStore.readManifest(file.parent);
      if (record == null || record['owner'] != p.basename(documentPath)) {
        continue;
      }
      final files = Map<String, dynamic>.from(record['files'] as Map);
      final entry = files[p.basename(file.path)];
      if (entry is! Map ||
          await FileSystemEntity.type(file.path, followLinks: false) !=
              FileSystemEntityType.file) {
        continue;
      }
      if (await ResourceAssetStore.digest(file) != entry['sha256']) continue;
      await file.delete();
      files.remove(p.basename(file.path));
      await atomicWrite(
        File(p.join(file.parent.path, resourceManifestName)),
        jsonEncode({...record, 'files': files}),
      );
    }
    for (final path
        in images
            .where((image) => image.created)
            .map((image) => p.dirname(image.path))
            .toSet()) {
      final directory = Directory(path);
      if (await FileSystemEntity.type(path, followLinks: false) !=
          FileSystemEntityType.directory) {
        continue;
      }
      final record = await ResourceAssetStore.readManifest(directory);
      if (record?['owner'] != p.basename(documentPath) ||
          record?['createdDirectory'] != true ||
          (record?['files'] as Map?)?.isEmpty != true) {
        continue;
      }
      final entries = await directory.list(followLinks: false).toList();
      if (entries.length == 1 &&
          p.basename(entries.single.path) == resourceManifestName) {
        await File(p.join(path, resourceManifestName)).delete();
        await directory.delete();
      }
    }
  }
}

Future<String> _resourceBytesDigest(Uint8List bytes) =>
    Isolate.run(() => sha256.convert(bytes).toString());
