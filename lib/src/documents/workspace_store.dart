import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../mobile/mobile_path_restore.dart';
import '../providers/workspace_state.dart';

final workspaceStoreProvider = Provider<WorkspaceStore>(
  (ref) => WorkspaceStore(),
);

/// Persists immutable snapshots in order; a failed write does not block later saves.
class WorkspaceStore {
  Future<void> _pending = Future.value();

  Future<WorkspaceState?> restore(String? root) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('workspaceV1');
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final paths = MobilePathRestore(
      root,
      data['mobileDocumentsRoot'] as String?,
    );
    final documents = <OpenDocument>[];
    for (final item in data['documents'] as List) {
      final oldPath = item['path'] as String?;
      var doc = OpenDocument(
        id: item['id'] as String,
        path: paths.restore(
          oldPath,
          relative: item['mobileRelativePath'] as String?,
        ),
        text: item['text'] as String,
        saved: item['saved'] as String,
        lastEdited: (item['lastEdited'] as num?)?.toInt() ?? 0,
      );
      if (!doc.dirty && doc.path != null) {
        try {
          final text = await File(doc.path!).readAsString();
          doc = doc.copyWith(
            text: await paths.images(text, oldPath, doc.path),
            saved: text,
          );
        } catch (_) {
          /* Keep cached content if the file is missing or inaccessible. */
        }
      }
      doc = doc.copyWith(text: await paths.images(doc.text, oldPath, doc.path));
      documents.add(doc);
    }
    final requested = data['activeId'] as String?;
    return WorkspaceState(
      documents: documents,
      activeId: documents.any((d) => d.id == requested)
          ? requested
          : documents.firstOrNull?.id,
    );
  }

  Future<void> persist(WorkspaceState snapshot, Future<String?> rootFuture) {
    return _pending = _pending.catchError((Object _) {}).then((_) async {
      final root = await rootFuture;
      final data = <String, dynamic>{
        'activeId': snapshot.activeId,
        'mobileDocumentsRoot': ?root,
        'documents': [
          for (final d in snapshot.documents)
            {
              'id': d.id,
              'path': d.path,
              'text': d.text,
              'saved': d.saved,
              'lastEdited': d.lastEdited,
              if (root != null && d.path != null && p.isWithin(root, d.path!))
                'mobileRelativePath': p.relative(d.path!, from: root),
            },
        ],
      };
      final large =
          snapshot.documents.fold<int>(
            0,
            (size, d) => size + d.text.length + d.saved.length,
          ) >=
          128 * 1024;
      final raw = large ? await _encodeWorkspace(data) : jsonEncode(data);
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString('workspaceV1', raw)) {
        throw StateError('无法保存文档列表');
      }
    });
  }
}

Future<String> _encodeWorkspace(Map<String, dynamic> data) =>
    Isolate.run(() => jsonEncode(data));
