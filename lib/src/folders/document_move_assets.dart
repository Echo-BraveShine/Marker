import 'dart:convert';
import 'document_workspace.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../resources/resource_service.dart';
import '../l10n/message_catalog.dart';

class DocumentMoveAssets {
  const DocumentMoveAssets(this.moves, this.originals, this.updated);
  final Map<String, String> moves, originals, updated;
  static Future<DocumentMoveAssets> prepare(
    String source,
    String target,
  ) async {
    final parent = p.dirname(source);
    final conventional = p.join(parent, 'assets');
    final owned =
        <({String path, String? raw, Map<String, dynamic>? manifest})>[];
    await for (final entity in Directory(parent).list(followLinks: false)) {
      if (entity is! Directory) continue;
      final file = File(p.join(entity.path, '.marker-resources.json'));
      String? raw;
      Map<String, dynamic>? manifest;
      if (await file.exists()) {
        raw = await file.readAsString();
        try {
          manifest = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        } on FormatException {
          /* Unknown manifests are not assumed owned. */
        } on TypeError {
          /* Unknown manifests are not assumed owned. */
        }
      }
      if (manifest?['owner'] == p.basename(source) ||
          p.equals(entity.path, conventional) && raw == null) {
        owned.add((path: entity.path, raw: raw, manifest: manifest));
      }
    }
    owned.sort(
      (a, b) => a.path == b.path
          ? 0
          : p.equals(a.path, conventional)
          ? -1
          : p.equals(b.path, conventional)
          ? 1
          : a.path.compareTo(b.path),
    );
    final workspace = await DocumentWorkspace.isManaged(source);
    final moves = <String, String>{source: target};
    final originals = <String, String>{}, updated = <String, String>{};
    if (workspace && p.equals(p.dirname(source), p.dirname(target))) {
      final marker = p.join(p.dirname(source), DocumentWorkspace.markerName);
      originals[marker] = await File(marker).readAsString();
      updated[marker] = DocumentWorkspace.marker(target);
    }

    if (owned.length > 1) {
      throw const ResourceFailure.localized(
        AppMessage.folderInvalidDestination,
      );
    }
    for (var i = 0; i < owned.length; i++) {
      final entry = owned[i];
      final destination = p.join(p.dirname(target), 'assets');
      if (await FileSystemEntity.type(destination, followLinks: false) !=
          FileSystemEntityType.notFound) {
        final actual = await Directory(entry.path).resolveSymbolicLinks();
        final existing = await File(destination).resolveSymbolicLinks();
        if (!p.equals(actual, existing)) {
          throw const ResourceFailure.localized(
            AppMessage
                .anAssetFolderWithTheNewNameAlreadyExistsNothingWasRenamed,
          );
        }
      }
      moves[entry.path] = destination;
      if (entry.manifest != null && entry.raw != null) {
        final path = p.join(entry.path, '.marker-resources.json');
        originals[path] = entry.raw!;
        updated[path] = entry.manifest!['owner'] == p.basename(target)
            ? entry.raw!
            : jsonEncode({...entry.manifest!, 'owner': p.basename(target)});
      }
    }
    return DocumentMoveAssets(moves, originals, updated);
  }
}
