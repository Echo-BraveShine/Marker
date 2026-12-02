import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/new_document_service.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _Failure extends NewDocumentService {
  _Failure({this.leaveContent = false});
  final bool leaveContent;
  @override
  Future<void> createFile(File file) async {
    if (leaveContent) {
      await File(
        p.join(file.parent.path, 'keep.txt'),
      ).writeAsString('external');
    }
    throw const FileSystemException('simulated failure');
  }
}

void main() {
  late Directory root;
  setUp(
    () async =>
        root = await Directory.systemTemp.createTemp('marker-new-document-'),
  );
  tearDown(() => root.delete(recursive: true));
  test('plain creation makes only the Markdown file', () async {
    final path = await NewDocumentService().create(
      root.path,
      '中文 笔记',
      matchingFolder: false,
    );
    expect(path, p.join(root.path, '中文 笔记.md'));
    expect(await File(path).readAsString(), '');
    expect(await root.list().length, 1);
  });
  for (final extension in ['.md', '.markdown', '.MD']) {
    test('matching folder strips $extension and creates no assets', () async {
      final path = await NewDocumentService().create(
        root.path,
        'Note$extension',
        matchingFolder: true,
      );
      expect(path, p.join(root.path, 'Note', 'Note$extension'));
      expect(await File(path).readAsString(), '');
      expect(
        await Directory(p.join(root.path, 'Note'))
            .list()
            .where((entry) => !p.basename(entry.path).startsWith('.'))
            .length,
        1,
      );
    });
  }
  for (final folder in [false, true]) {
    test(
      'case insensitive ${folder ? "folder" : "file"} collision is not overwritten or merged',
      () async {
        if (folder) {
          await Directory(p.join(root.path, 'NOTE')).create();
        } else {
          await File(p.join(root.path, 'NOTE.md')).writeAsString('keep');
        }
        await expectLater(
          NewDocumentService().create(
            root.path,
            'note',
            matchingFolder: folder,
          ),
          throwsA(isA<ResourceFailure>()),
        );
        expect(await root.list().length, 1);
        if (!folder) {
          expect(
            await File(p.join(root.path, 'NOTE.md')).readAsString(),
            'keep',
          );
        }
      },
    );
  }
  test('failed creation removes only the new empty directory', () async {
    await expectLater(
      _Failure().create(root.path, 'note', matchingFolder: true),
      throwsA(isA<FileSystemException>()),
    );
    expect(await root.list().length, 0);
    await expectLater(
      _Failure(
        leaveContent: true,
      ).create(root.path, 'note', matchingFolder: true),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      await File(p.join(root.path, 'note', 'keep.txt')).readAsString(),
      'external',
    );
  });
  test('invalid names cannot create paths outside the chosen folder', () async {
    for (final name in ['../escape', 'a/b', 'CON', '.hidden', 'note.']) {
      await expectLater(
        NewDocumentService().create(root.path, name, matchingFolder: true),
        throwsA(isA<ResourceFailure>()),
      );
    }
    expect(await root.list().length, 0);
  });
}
