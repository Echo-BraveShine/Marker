import 'dart:io';
import 'document_workspace.dart';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import '../resources/resource_service.dart';
import 'folder_operations.dart';

/// Creates only new entries; existing folders are never merged or overwritten.
class NewDocumentService {
  String filename(String input) =>
      FolderOperations.validateName(input, document: true);
  String target(
    String directory,
    String input, {
    required bool matchingFolder,
  }) {
    final name = filename(input);
    return matchingFolder
        ? p.join(
            directory,
            FolderOperations.validateName(p.basenameWithoutExtension(name)),
            name,
          )
        : p.join(directory, name);
  }

  Future<String> create(
    String directory,
    String input, {
    required bool matchingFolder,
  }) async {
    final name = filename(input);
    final parent = Directory(directory);
    final stem = FolderOperations.validateName(
      p.basenameWithoutExtension(name),
    );
    final entryName = matchingFolder ? stem : name;
    await for (final entry in parent.list(followLinks: false)) {
      if (p.basename(entry.path).toLowerCase() == entryName.toLowerCase()) {
        throw ResourceFailure.localized(
          matchingFolder
              ? AppMessage.theFolderAlreadyExistsChooseAnotherName
              : AppMessage.aFileWithThisNameAlreadyExists,
        );
      }
    }
    if (!matchingFolder) {
      final file = File(p.join(directory, name));
      await createFile(file);
      return file.path;
    }
    final folder = Directory(p.join(directory, stem));
    if (FileSystemEntity.typeSync(folder.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const ResourceFailure.localized(
        AppMessage.theFolderAlreadyExistsChooseAnotherName,
      );
    }
    folder.createSync();
    File? createdDocument, createdMarker;
    final markerText = DocumentWorkspace.marker(p.join(folder.path, name));
    try {
      final file = File(p.join(folder.path, name));
      await createFile(file);
      createdDocument = file;
      final marker = File(p.join(folder.path, DocumentWorkspace.markerName));
      await marker.create(exclusive: true);
      createdMarker = marker;
      await marker.writeAsString(markerText, flush: true);
      return file.path;
    } catch (_) {
      if (createdMarker != null && await createdMarker.exists()) {
        final value = await createdMarker.readAsString();
        if (value.isEmpty || value == markerText) await createdMarker.delete();
      }
      if (createdDocument != null &&
          await createdDocument.exists() &&
          await createdDocument.length() == 0) {
        await createdDocument.delete();
      }
      // Do not remove content that another operation may have added.
      if (await folder.exists() &&
          await folder.list(followLinks: false).isEmpty) {
        await folder.delete();
      }
      rethrow;
    }
  }

  Future<void> createFile(File file) async {
    await file.create(exclusive: true);
  }
}
