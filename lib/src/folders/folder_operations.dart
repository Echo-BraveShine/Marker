import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../resources/resource_service.dart';
import '../l10n/message_catalog.dart';

/// File operations are constrained to a selected root, including resolved links.
class FolderOperations {
  const FolderOperations(this.root);
  final String root;

  static String validateName(String input, {bool document = false}) {
    final name = input.trim();
    if (name.isEmpty ||
        name.startsWith('.') ||
        name.endsWith('.') ||
        name != input ||
        utf8.encode(name).length > 240 ||
        RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f]').hasMatch(name) ||
        RegExp(
          r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)',
          caseSensitive: false,
        ).hasMatch(name)) {
      throw ResourceFailure.localized(
        document
            ? AppMessage.invalidDocumentName
            : AppMessage.enterAValidFolderName,
      );
    }
    if (!document) return name;
    return {'.md', '.markdown'}.contains(p.extension(name).toLowerCase())
        ? name
        : '$name.md';
  }

  Future<String> checkedDirectory(String directory) async {
    final canonicalRoot = await Directory(root).resolveSymbolicLinks();
    final canonical = await Directory(directory).resolveSymbolicLinks();
    if (!p.equals(canonicalRoot, canonical) &&
        !p.isWithin(canonicalRoot, canonical)) {
      throw const ResourceFailure.localized(
        AppMessage.chooseTheContainingFolderOrOneOfItsParentFolders,
      );
    }
    return canonical;
  }

  Future<String> create(
    String directory,
    String input, {
    required bool document,
  }) async {
    final parent = await checkedDirectory(directory);
    final name = validateName(input, document: document);
    // A workspace should remain portable to case-insensitive file systems.
    await for (final entry in Directory(parent).list(followLinks: false)) {
      if (p.basename(entry.path).toLowerCase() == name.toLowerCase()) {
        throw ResourceFailure.localized(
          document
              ? AppMessage.aFileWithThisNameAlreadyExists
              : AppMessage.theFolderAlreadyExistsChooseAnotherName,
        );
      }
    }
    final target = p.join(p.normalize(p.absolute(directory)), name);
    if (document) {
      await File(target).create(exclusive: true);
    } else {
      await Directory(target).create();
    }
    return target;
  }
}
