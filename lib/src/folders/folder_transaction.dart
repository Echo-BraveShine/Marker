import 'document_move_assets.dart';
import 'dart:io';
import 'dart:isolate';
import 'package:path/path.dart' as p;
import '../resources/resource_service.dart';
import '../l10n/message_catalog.dart';
import 'folder_operations.dart';
import 'folder_links.dart';
part 'folder_commit.dart';

/// A validated, in-memory transaction. Files are checked again at commit time.
class FolderTransaction {
  FolderTransaction._(
    this.root,
    this.source,
    this.target,
    this.canonicalRoot,
    this.originals,
    this.updated,
    this.inventory,
    this.references, {
    this.documentMode = false,
    this.fileMoves = const {},
    this.extraOriginals = const {},
    this.extraUpdated = const {},
  });
  final String root, source, canonicalRoot;
  final String? target;
  final Map<String, String> originals, updated;
  final Map<String, ({int size, int modified, String type})> inventory;
  final int references;
  final bool documentMode;
  final Map<String, String> fileMoves, extraOriginals, extraUpdated;
  Map<String, String> get moves => documentMode ? fileMoves : {source: ?target};
  bool contains(String path) => documentMode
      ? moves.keys.any(
          (key) =>
              p.equals(key, path) || key != source && p.isWithin(key, path),
        )
      : p.equals(path, source) || p.isWithin(source, path);
  String mapped(String path) {
    var normalized = p.normalize(p.absolute(path));
    if (!p.equals(root, canonicalRoot) &&
        (p.equals(canonicalRoot, normalized) ||
            p.isWithin(canonicalRoot, normalized))) {
      normalized = p.normalize(
        p.join(root, p.relative(normalized, from: canonicalRoot)),
      );
    }
    if (target == null || !contains(normalized)) return normalized;
    if (documentMode) {
      for (final move in moves.entries) {
        if (p.equals(move.key, normalized) ||
            move.key != source && p.isWithin(move.key, normalized)) {
          return p.normalize(
            p.join(move.value, p.relative(normalized, from: move.key)),
          );
        }
      }
      return normalized;
    }
    return p.normalize(p.join(target!, p.relative(normalized, from: source)));
  }

  int get documentCount => originals.keys.where(contains).length;
  int get changedDocuments => updated.length;

  static Future<FolderTransaction> prepare({
    required String root,
    required String source,
    String? target,
    ResourceCancellation? cancellation,
    bool documentMode = false,
  }) async {
    cancellation?.check();
    root = p.normalize(p.absolute(root));
    source = p.normalize(p.absolute(source));
    target = target == null ? null : p.normalize(p.absolute(target));
    final operations = FolderOperations(root);
    final canonicalRoot = await operations.checkedDirectory(root);
    if (p.equals(source, root) ||
        !p.isWithin(root, source) ||
        await FileSystemEntity.type(source, followLinks: false) !=
            (documentMode
                ? FileSystemEntityType.file
                : FileSystemEntityType.directory)) {
      throw const ResourceFailure.localized(
        AppMessage.folderInvalidDestination,
      );
    }
    await operations.checkedDirectory(
      documentMode ? p.dirname(source) : source,
    );
    if (documentMode &&
        (target == null ||
            !['.md', '.markdown'].contains(p.extension(source).toLowerCase()) ||
            ![
              '.md',
              '.markdown',
            ].contains(p.extension(target).toLowerCase()))) {
      throw const ResourceFailure.localized(
        AppMessage.folderInvalidDestination,
      );
    }
    if (target != null) {
      FolderOperations.validateName(p.basename(target), document: documentMode);
      if (!p.isWithin(root, target) ||
          source == target ||
          p.isWithin(source, target)) {
        throw const ResourceFailure.localized(
          AppMessage.folderInvalidDestination,
        );
      }
      final parent = await operations.checkedDirectory(p.dirname(target));
      await for (final entry in Directory(parent).list(followLinks: false)) {
        if (p.basename(entry.path).toLowerCase() ==
            p.basename(target).toLowerCase()) {
          final actualSource = await File(source).resolveSymbolicLinks();
          final existing = await entry.resolveSymbolicLinks();
          if (!p.equals(actualSource, existing)) {
            throw const ResourceFailure.localized(
              AppMessage.theFolderAlreadyExistsChooseAnotherName,
            );
          }
        }
      }
    }
    final assets = documentMode
        ? await DocumentMoveAssets.prepare(source, target!)
        : const DocumentMoveAssets({}, {}, {});
    final documents = <String, String>{};
    var bytes = 0;
    var entries = 0;
    Future<void> scan(String directory) async {
      await for (final entry in Directory(directory).list(followLinks: false)) {
        cancellation?.check();
        if (++entries > 50000) {
          throw const ResourceFailure.localized(AppMessage.folderTooLarge);
        }
        final name = p.basename(entry.path);
        if (name.startsWith('.marker-move-') ||
            name.startsWith('.marker-delete-') ||
            name.startsWith('.marker-workspace-')) {
          throw ResourceFailure.localized(AppMessage.folderRollbackFailed, {
            'p0': entry.path,
          });
        }
        if (entry is Link) {
          if (target != null &&
              (p.isWithin(source, entry.path) ||
                  assets.moves.keys
                      .where((key) => key != source)
                      .any((key) => p.isWithin(key, entry.path)))) {
            throw const ResourceFailure.localized(
              AppMessage.folderUnsupportedReferences,
            );
          }
          continue;
        }
        if (entry is Directory) {
          await scan(entry.path);
        }
        if (entry is File &&
            {
              '.md',
              '.markdown',
            }.contains(p.extension(entry.path).toLowerCase())) {
          final length = await entry.length();
          bytes += length;
          if (documents.length >= 4096 ||
              length > 16 * 1024 * 1024 ||
              bytes > 64 * 1024 * 1024) {
            throw const ResourceFailure.localized(AppMessage.folderTooLarge);
          }
          documents[entry.path] = await entry.readAsString();
        }
      }
    }

    await scan(root);
    final inventory = await _captureInventory(
      source,
      assets.moves.keys.where((key) => key != source),
    );
    final provisional = FolderTransaction._(
      root,
      source,
      target,
      canonicalRoot,
      documents,
      {},
      inventory,
      0,
      documentMode: documentMode,
      fileMoves: assets.moves,
      extraOriginals: assets.originals,
      extraUpdated: assets.updated,
    );
    cancellation?.check();
    final transformed = await Isolate.run(() {
      final updates = <String, String>{};
      var references = 0;
      for (final entry in documents.entries) {
        for (final link in folderLinks(entry.value)) {
          final local = folderLocalTarget(link.source, entry.key);
          if (local != null) {
            var normalized = local;
            if (!p.equals(root, canonicalRoot) &&
                p.isWithin(canonicalRoot, local)) {
              normalized = p.join(root, p.relative(local, from: canonicalRoot));
            }
            if (provisional.contains(normalized) &&
                !provisional.contains(entry.key)) {
              references++;
            }
          }
        }
        if (target != null) {
          final text = rewriteFolderLinks(
            entry.value,
            entry.key,
            provisional.mapped(entry.key),
            provisional.mapped,
          );
          if (text != entry.value) updates[entry.key] = text;
        }
      }
      return (updates: updates, references: references);
    });
    cancellation?.check();
    return FolderTransaction._(
      root,
      source,
      target,
      canonicalRoot,
      documents,
      transformed.updates,
      inventory,
      transformed.references,
      documentMode: documentMode,
      fileMoves: assets.moves,
      extraOriginals: assets.originals,
      extraUpdated: assets.updated,
    );
  }

  static Future<Map<String, ({int size, int modified, String type})>>
  _inventory(String source) async {
    final result = <String, ({int size, int modified, String type})>{};
    if (await FileSystemEntity.type(source, followLinks: false) ==
        FileSystemEntityType.file) {
      final stat = await File(source).stat();
      result[''] = (
        size: stat.size,
        modified: stat.modified.microsecondsSinceEpoch,
        type: stat.type.toString(),
      );
      return result;
    }
    await for (final entry in Directory(
      source,
    ).list(recursive: true, followLinks: false)) {
      if (result.length >= 50000) {
        throw const ResourceFailure.localized(AppMessage.folderTooLarge);
      }
      final stat = await entry.stat();
      result[p.relative(entry.path, from: source)] = (
        size: stat.size,
        modified: stat.modified.microsecondsSinceEpoch,
        type: stat.type.toString(),
      );
    }
    return result;
  }

  static Future<Map<String, ({int size, int modified, String type})>>
  _captureInventory(String source, Iterable<String> assets) async {
    final result = await _inventory(source);
    for (final directory in assets) {
      for (final entry in (await _inventory(directory)).entries) {
        result['$directory/${entry.key}'] = entry.value;
      }
    }
    return result;
  }

  Future<Set<String>> _currentMarkdownPaths() async {
    final paths = <String>{};
    var count = 0;
    await for (final entry in Directory(
      root,
    ).list(recursive: true, followLinks: false)) {
      if (++count > 50000) {
        throw const ResourceFailure.localized(AppMessage.folderTooLarge);
      }
      if (entry is File &&
          {
            '.md',
            '.markdown',
          }.contains(p.extension(entry.path).toLowerCase())) {
        paths.add(entry.path);
      }
    }
    return paths;
  }

  Future<void> _validate() async {
    final paths = await _currentMarkdownPaths();
    if (paths.length != originals.length ||
        paths.any((path) => !originals.containsKey(path))) {
      throw ResourceConflict();
    }
    final current = await _captureInventory(
      source,
      fileMoves.keys.where((key) => key != source),
    );
    if (current.length != inventory.length ||
        inventory.entries.any((e) => current[e.key] != e.value)) {
      throw ResourceConflict();
    }
    for (final entry in {...originals, ...extraOriginals}.entries) {
      if (await File(entry.key).readAsString() != entry.value) {
        throw ResourceConflict();
      }
    }
  }

  Future<void> _validatePublished() async {
    final expected = {
      for (final entry in originals.entries)
        mapped(entry.key): updated[entry.key] ?? entry.value,
    };
    final paths = await _currentMarkdownPaths();
    if (paths.length != expected.length ||
        paths.any((path) => !expected.containsKey(path))) {
      throw ResourceConflict();
    }
    for (final entry in {
      ...expected,
      for (final entry in extraOriginals.entries)
        mapped(entry.key): extraUpdated[entry.key] ?? entry.value,
    }.entries) {
      if (await File(entry.key).readAsString() != entry.value) {
        throw ResourceConflict();
      }
    }
  }

  Future<void> relocate(
    DocumentResourceService resources, {
    ResourceCancellation? cancellation,
  }) => _relocate(resources, cancellation: cancellation);
  Future<void> delete(
    Future<void> Function(String) trash, {
    ResourceCancellation? cancellation,
  }) => _delete(trash, cancellation: cancellation);
}
