import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_operations.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

void main() {
  test('names are portable and cannot escape or become hidden files', () {
    for (final name in [
      '',
      '.',
      '..',
      '../bad',
      r'a\b',
      '/tmp/a',
      'x:y',
      '.hidden',
      'trailing.',
      ' space ',
      'CON',
      'aux.md',
      'COM1.txt',
      'LPT9',
      'a\u0000b',
    ]) {
      expect(
        () => FolderOperations.validateName(name),
        throwsA(isA<ResourceFailure>()),
        reason: name,
      );
    }
    expect(FolderOperations.validateName('中文 笔记', document: true), '中文 笔记.md');
    expect(
      FolderOperations.validateName('Notes.MARKDOWN', document: true),
      'Notes.MARKDOWN',
    );
  });

  test(
    'create nested folder and empty document without touching existing files',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'marker-folder-create-',
      );
      addTearDown(() => root.delete(recursive: true));
      final operations = FolderOperations(root.path);
      final directory = await operations.create(
        root.path,
        '资料',
        document: false,
      );
      final document = await operations.create(directory, '笔记', document: true);
      expect(await File(document).readAsString(), '');
      await File(document).writeAsString('# keep');
      await expectLater(
        operations.create(directory, '笔记.MD', document: true),
        throwsA(isA<ResourceFailure>()),
      );
      await expectLater(
        operations.create(root.path, '资料', document: false),
        throwsA(isA<ResourceFailure>()),
      );
      expect(await File(document).readAsString(), '# keep');
    },
  );

  test('creating outside the selected root is rejected', () async {
    final root = await Directory.systemTemp.createTemp('marker-folder-root-');
    final outside = await Directory.systemTemp.createTemp(
      'marker-folder-outside-',
    );
    addTearDown(() async {
      await root.delete(recursive: true);
      await outside.delete(recursive: true);
    });
    await expectLater(
      FolderOperations(root.path).create(outside.path, 'bad', document: true),
      throwsA(isA<ResourceFailure>()),
    );
    expect(await outside.list().isEmpty, isTrue);
  });

  test('directory symlink cannot grant access outside the root', () async {
    if (Platform.isWindows) {
      return; // Creating symlinks requires host privileges.
    }
    final root = await Directory.systemTemp.createTemp('marker-folder-links-');
    final outside = await Directory.systemTemp.createTemp(
      'marker-folder-target-',
    );
    addTearDown(() async {
      await root.delete(recursive: true);
      await outside.delete(recursive: true);
    });
    final link = await Link(p.join(root.path, 'escape')).create(outside.path);
    await expectLater(
      FolderOperations(root.path).create(link.path, 'bad', document: true),
      throwsA(isA<ResourceFailure>()),
    );
    expect(await outside.list().isEmpty, isTrue);
  });
}
