import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

class DocumentWorkspace {
  static const markerName = '.marker-workspace.json';
  static const manifestName = '.marker-resources.json';
  static String marker(String document) =>
      jsonEncode({'schema': 1, 'document': p.basename(document)});
  static bool matchesFolder(String document) =>
      p.basename(p.dirname(document)).toLowerCase() ==
      p.basenameWithoutExtension(document).toLowerCase();
  static Future<bool> isManaged(String document) async {
    final file = File(p.join(p.dirname(document), markerName));
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return false;
    }
    try {
      final data = jsonDecode(await file.readAsString());
      return data is Map &&
          data['schema'] == 1 &&
          data['document'] == p.basename(document);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isWorkspace(String document) async =>
      matchesFolder(document) || await isManaged(document);
}
