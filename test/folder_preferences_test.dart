import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_preferences.dart';
import 'package:marker/src/folders/folder_transaction.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final deleting in [false, true]) {
    test(
      '${deleting ? "delete" : "move"} updates expanded directories and mobile import paths',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'marker-folder-preferences-',
        );
        addTearDown(() => root.delete(recursive: true));
        final source = p.join(root.path, 'notes');
        final archive = p.join(root.path, 'archive');
        final target = deleting ? null : p.join(archive, 'notes');
        await Directory(p.join(source, 'nested')).create(recursive: true);
        await Directory(archive).create();
        await File(p.join(source, 'note.md')).writeAsString('note');
        SharedPreferences.setMockInitialValues({
          'folderExpanded:${root.path}': ['notes'],
          'folderExpanded:$source': ['nested'],
          'mobileImportsV1': jsonEncode({
            'imported': p.join('notes', 'note.md'),
            'other': 'keep.md',
          }),
        });
        final plan = await FolderTransaction.prepare(
          root: root.path,
          source: source,
          target: target,
        );
        await updateFolderPreferences(plan, mobileRoot: root.path);
        final prefs = await SharedPreferences.getInstance();
        final index = jsonDecode(prefs.getString('mobileImportsV1')!) as Map;
        expect(index['other'], 'keep.md');
        expect(prefs.getStringList('folderExpanded:$source'), isNull);
        if (deleting) {
          expect(index.containsKey('imported'), isFalse);
          expect(prefs.getStringList('folderExpanded:${root.path}'), isEmpty);
        } else {
          expect(index['imported'], p.join('archive', 'notes', 'note.md'));
          expect(prefs.getStringList('folderExpanded:$target'), ['nested']);
          expect(prefs.getStringList('folderExpanded:${root.path}'), [
            'archive',
          ]);
          expect(prefs.getStringList('folderExpanded:$archive'), ['notes']);
        }
      },
    );
  }
}
