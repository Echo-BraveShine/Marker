import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_transaction.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _Failure extends DocumentResourceService {
  var calls = 0;
  @override
  Future<void> updateExistingDocument(
    File file,
    String text,
    String expected,
  ) async {
    await super.updateExistingDocument(file, text, expected);
    if (++calls == 2) {
      throw const FileSystemException('failure after publication');
    }
  }
}

void main() {
  late Directory root;
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  Future<void> write(String name, String text) async {
    final file = File(path(name));
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }

  setUp(
    () async =>
        root = await Directory.systemTemp.createTemp('marker-document-move-'),
  );
  tearDown(() => root.delete(recursive: true));

  test(
    'move and rename carries owned assets, updates owner and all workspace references',
    () async {
      await write('note.md', '![owned](assets/a.png)\n![shared](shared.png)');
      await write('assets/a.png', 'image');
      await write(
        'assets/.marker-resources.json',
        '{"owner":"note.md","files":{}}',
      );
      await write('shared.png', 'shared');
      await write(
        'index.md',
        '[note](note.md#title)\n![shared owned](assets/a.png)',
      );
      await Directory(path('archive')).create();
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: path('note.md'),
        target: path('archive/Renamed.md'),
        documentMode: true,
      );
      await plan.relocate(DocumentResourceService());
      expect(await File(path('note.md')).exists(), isFalse);
      expect(await Directory(path('assets')).exists(), isFalse);
      expect(
        await File(path('archive/Renamed.md')).readAsString(),
        '![owned](assets/a.png)\n![shared](../shared.png)',
      );
      expect(
        await File(path('index.md')).readAsString(),
        '[note](archive/Renamed.md#title)\n![shared owned](archive/assets/a.png)',
      );
      expect(
        (jsonDecode(
              await File(
                path('archive/assets/.marker-resources.json'),
              ).readAsString(),
            )
            as Map)['owner'],
        'Renamed.md',
      );
      expect(await File(path('shared.png')).readAsString(), 'shared');
    },
  );

  test(
    'failed content publication restores source, assets, owner metadata and backlinks',
    () async {
      await write('note.md', '![owned](assets/a.png)');
      await write('assets/a.png', 'image');
      const manifest = '{"owner":"note.md"}';
      await write('assets/.marker-resources.json', manifest);
      await write('index.md', '[note](note.md)');
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: path('note.md'),
        target: path('Renamed.md'),
        documentMode: true,
      );
      await expectLater(
        plan.relocate(_Failure()),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        await File(path('note.md')).readAsString(),
        '![owned](assets/a.png)',
      );
      expect(
        await File(path('assets/.marker-resources.json')).readAsString(),
        manifest,
      );
      expect(await File(path('index.md')).readAsString(), '[note](note.md)');
      expect(await File(path('Renamed.md')).exists(), isFalse);
    },
  );

  test('case-only document rename and asset rename work together', () async {
    await write('Note.md', '![owned](assets/a.png)');
    await write('assets/a.png', 'image');
    await write('index.md', '[note](Note.md)');
    final plan = await FolderTransaction.prepare(
      root: root.path,
      source: path('Note.md'),
      target: path('note.md'),
      documentMode: true,
    );
    await plan.relocate(DocumentResourceService());
    expect(
      await File(path('note.md')).readAsString(),
      '![owned](assets/a.png)',
    );
    expect(await File(path('index.md')).readAsString(), '[note](note.md)');
  });

  test(
    'owned asset collisions block the operation without overwriting',
    () async {
      await write('note.md', '![owned](assets/a.png)');
      await write('assets/a.png', 'image');
      await write('assets/keep.png', 'keep');
      await write('Renamed.md', 'existing');
      await expectLater(
        FolderTransaction.prepare(
          root: root.path,
          source: path('note.md'),
          target: path('Renamed.md'),
          documentMode: true,
        ),
        throwsA(isA<ResourceFailure>()),
      );
      expect(await File(path('note.md')).exists(), isTrue);
      expect(await File(path('assets/keep.png')).readAsString(), 'keep');
    },
  );
}
