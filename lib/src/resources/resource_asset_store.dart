import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_models.dart';

const resourceManifestName = '.marker-resources.json';

/// Shared asset naming, ownership records and safe file allocation.
abstract final class ResourceAssetStore {
  static String token() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';

  static String stem(String path) => p.basenameWithoutExtension(path);

  static String safeName(String input) {
    var name = p
        .basename(input)
        .replaceAll(RegExp(r'[\x00-\x1f<>:"/\\|?*]'), '-')
        .trim()
        .replaceAll(RegExp(r'[. ]+$'), '');
    if (name.isEmpty ||
        RegExp(
          r'^(con|prn|aux|nul|com\d|lpt\d)(?:\.|$)',
          caseSensitive: false,
        ).hasMatch(name)) {
      name = 'image-$name';
    }
    if (name.length > 100) {
      name =
          '${String.fromCharCodes(p.basenameWithoutExtension(name).runes.take(48))}${p.extension(name)}';
    }
    return name;
  }

  static Future<String> digest(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();

  static Future<void> plainDirectory(Directory directory) async {
    final type = await FileSystemEntity.type(
      directory.path,
      followLinks: false,
    );
    if (type == FileSystemEntityType.link ||
        (type != FileSystemEntityType.notFound &&
            type != FileSystemEntityType.directory)) {
      throw const ResourceFailure.localized(
        AppMessage.theResourceDirectoryIsNotARegularDirectory,
      );
    }
  }

  static Future<Map<String, dynamic>?> readManifest(Directory directory) async {
    final file = File(p.join(directory.path, resourceManifestName));
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    try {
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      if (data['schema'] != 1 ||
          data['files'] is! Map ||
          data['owner'] is! String) {
        return null;
      }
      return data;
    } catch (_) {
      return null;
    }
  }

  static Future<File> uniqueFile(Directory directory, String name) async {
    final existing = {
      await for (final entity in directory.list())
        p.basename(entity.path).toLowerCase(),
    };
    final stem = p.basenameWithoutExtension(name), ext = p.extension(name);
    for (var i = 1; i < 10000; i++) {
      final filename = i == 1 ? name : '$stem-$i$ext';
      if (!existing.contains(filename.toLowerCase())) {
        final file = File(p.join(directory.path, filename));
        try {
          return await file.create(exclusive: true);
        } on FileSystemException {
          if (await file.exists()) continue;
          rethrow;
        }
      }
    }
    throw const ResourceFailure.localized(AppMessage.tooManyImageNameConflicts);
  }
}
