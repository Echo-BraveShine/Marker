import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../resources/resource_service.dart';
import 'sample_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Installed by the executable; embedded previews can omit filesystem access.
final sampleDocumentStoreProvider = Provider<SampleDocumentStore?>(
  (ref) => null,
);

class SampleDocumentStore {
  SampleDocumentStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationDocumentsDirectory;
  final Future<Directory> Function() _directory;
  static const initializedKey = 'sampleDocumentInitializedV1';

  Future<String?> initialize(String content) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(initializedKey) == true) return null;
    return open(content);
  }

  static bool isOlderBundledSample(String text) {
    final normalized = text.replaceAll('\r\n', '\n');
    return normalized == legacyDefaultMarkdown.replaceAll('\r\n', '\n') ||
        sha256.convert(utf8.encode(normalized)).toString() ==
            previousBundledSampleSha256;
  }

  /// Update only an unchanged shipped example in our own managed location.
  Future<bool> upgradeIfUnmodified(String path, String content) async {
    try {
      final root = await _directory();
      final file = File(p.join(root.path, 'Marker Examples', 'Welcome.md'));
      if (!p.equals(p.absolute(path), p.absolute(file.path))) return false;
      if (!await file.exists() || await FileSystemEntity.isLink(file.path)) {
        return false;
      }
      final current = await file.readAsString();
      if (!isOlderBundledSample(current)) return false;
      await DocumentResourceService().updateExistingDocument(
        file,
        content,
        current,
      );
      return true;
    } on ResourceConflict {
      return false;
    } on FileSystemException {
      return false;
    }
  }

  /// Explicit reopening recreates a missing example, never overwrites edits.
  Future<String> open(String content) async {
    final root = await _directory();
    final file = File(p.join(root.path, 'Marker Examples', 'Welcome.md'));
    await file.parent.create(recursive: true);
    if (!await file.exists()) {
      await file.writeAsString(content, flush: true);
    } else {
      final current = await file.readAsString();
      if (isOlderBundledSample(current)) {
        try {
          await DocumentResourceService().updateExistingDocument(
            file,
            content,
            current,
          );
        } on ResourceConflict {
          // An external editor changed it during the upgrade; open its version.
        }
      }
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(initializedKey, true)) {
      throw StateError('Could not persist example initialization');
    }
    return file.path;
  }
}
