import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'folder_transaction.dart';

/// Update UI paths/import deduplication only after the disk transaction commits.
Future<void> updateFolderPreferences(
  FolderTransaction plan, {
  String? mobileRoot,
}) async {
  final prefs = await SharedPreferences.getInstance();
  const prefix = 'folderExpanded:';
  final previous = <String>{};
  final updated = <String, Set<String>>{};
  for (final key in prefs.getKeys().where((key) => key.startsWith(prefix))) {
    final directory = key.substring(prefix.length);
    if (!p.equals(directory, plan.root) && !p.isWithin(plan.root, directory)) {
      continue;
    }
    previous.add(key);
    if (plan.target == null && plan.contains(directory)) continue;
    final next = plan.mapped(directory);
    final values = updated.putIfAbsent('$prefix$next', () => <String>{});
    for (final name in prefs.getStringList(key) ?? <String>[]) {
      final child = p.join(directory, name);
      if (plan.target == null && plan.contains(child)) continue;
      final mapped = plan.mapped(child);
      if (p.equals(p.dirname(mapped), next)) {
        values.add(p.basename(mapped));
      } else {
        updated
            .putIfAbsent('$prefix${p.dirname(mapped)}', () => <String>{})
            .add(p.basename(mapped));
      }
    }
  }
  if (plan.target != null) {
    var child = plan.documentMode ? p.dirname(plan.target!) : plan.target!;
    while (p.isWithin(plan.root, child)) {
      final parent = p.dirname(child);
      updated
          .putIfAbsent('$prefix$parent', () => <String>{})
          .add(p.basename(child));
      child = parent;
    }
  }
  for (final key in previous.difference(updated.keys.toSet())) {
    await prefs.remove(key);
  }
  for (final entry in updated.entries) {
    await prefs.setStringList(entry.key, entry.value.toList());
  }
  if (mobileRoot == null) return;
  final raw = prefs.getString('mobileImportsV1');
  if (raw == null) return;
  try {
    final index = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    var changed = false;
    for (final key in index.keys.toList()) {
      final relative = index[key];
      if (relative is! String || p.isAbsolute(relative)) continue;
      final path = p.normalize(p.join(mobileRoot, relative));
      if (!plan.contains(path)) continue;
      changed = true;
      if (plan.target == null) {
        index.remove(key);
      } else {
        index[key] = p.relative(plan.mapped(path), from: mobileRoot);
      }
    }
    if (changed) await prefs.setString('mobileImportsV1', jsonEncode(index));
  } on FormatException {
    // Obsolete/corrupt import indices must not undo a successful file operation.
  } on TypeError {
    // Preserve an unknown format instead of replacing it.
  }
}
