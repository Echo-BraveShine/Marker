import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_links.dart';
import 'package:marker/src/folders/folder_transaction.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _FailingWriter extends DocumentResourceService {
  _FailingWriter({this.afterPublication = false});
  final bool afterPublication;
  var calls = 0;
  @override
  Future<void> updateExistingDocument(
    File target,
    String text,
    String expected,
  ) async {
    calls++;
    if (calls == 2 && !afterPublication) {
      throw const FileSystemException('Simulated write failure');
    }
    await super.updateExistingDocument(target, text, expected);
    if (calls == 2 && afterPublication) {
      throw const FileSystemException('Simulated post-write failure');
    }
  }
}

class _CancellingWriter extends DocumentResourceService {
  _CancellingWriter(this.token);
  final ResourceCancellation token;
  @override
  Future<void> updateExistingDocument(
    File target,
    String text,
    String expected,
  ) async {
    await super.updateExistingDocument(target, text, expected);
    token.cancelled = true;
  }
}

class _ExternalEditingWriter extends DocumentResourceService {
  _ExternalEditingWriter(this.external);
  final File external;
  var edited = false;
  @override
  Future<void> updateExistingDocument(
    File target,
    String text,
    String expected,
  ) async {
    await super.updateExistingDocument(target, text, expected);
    if (!edited) {
      edited = true;
      await external.writeAsString('[external](notes/a.md)');
    }
  }
}

void main() {
  late Directory root;
  Future<void> write(String relative, String text) async {
    final file = File(p.join(root.path, relative));
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }

  setUp(
    () async => root = await Directory.systemTemp.createTemp(
      'marker-folder-transaction-',
    ),
  );
  tearDown(() async => root.delete(recursive: true));
  String at(String relative) => p.joinAll([root.path, ...relative.split('/')]);
  String map(String path) => p.isWithin(at('notes'), path)
      ? p.join(at('archive/notes'), p.relative(path, from: at('notes')))
      : path;

  test('Unicode reference labels use the same normalization as Markdown', () {
    const source = '[note][STRASSE]\n\n[Straße]: notes/a.md';
    expect(
      rewriteFolderLinks(source, at('index.md'), at('index.md'), map),
      '[note][STRASSE]\n\n[Straße]: archive/notes/a.md',
    );
  });

  test(
    'an external edit during publication is preserved and the relocation is rolled back',
    () async {
      await write('notes/a.md', '[home](../index.md)');
      await write('index.md', 'original index');
      await Directory(at('archive')).create();
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('archive/notes'),
      );
      await expectLater(
        plan.relocate(_ExternalEditingWriter(File(at('index.md')))),
        throwsA(isA<ResourceConflict>()),
      );
      expect(
        await File(at('notes/a.md')).readAsString(),
        '[home](../index.md)',
      );
      expect(
        await File(at('index.md')).readAsString(),
        '[external](notes/a.md)',
      );
      expect(await Directory(at('archive/notes')).exists(), isFalse);
    },
  );

  test('links in footnotes retain footnote syntax while paths are updated', () {
    const source = 'Text[^note]\n\n[^note]: [note](notes/a.md)';
    expect(
      rewriteFolderLinks(source, at('index.md'), at('index.md'), map),
      'Text[^note]\n\n[^note]: [note](archive/notes/a.md)',
    );
  });

  test(
    'cancelling after the first update rolls back the entire relocation',
    () async {
      await write('notes/a.md', '[home](../index.md)');
      await write('index.md', '[note](notes/a.md)');
      await Directory(at('archive')).create();
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('archive/notes'),
      );
      final token = ResourceCancellation();
      await expectLater(
        plan.relocate(_CancellingWriter(token), cancellation: token),
        throwsA(isA<ResourceCancelled>()),
      );
      expect(
        await File(at('notes/a.md')).readAsString(),
        '[home](../index.md)',
      );
      expect(await File(at('index.md')).readAsString(), '[note](notes/a.md)');
      expect(await Directory(at('archive/notes')).exists(), isFalse);
    },
  );

  test(
    'hidden Markdown references are updated rather than silently skipped',
    () async {
      await write('notes/a.md', 'original');
      await write('.drafts/index.md', '[note](../notes/a.md)');
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('renamed'),
      );
      await plan.relocate(DocumentResourceService());
      expect(
        await File(at('.drafts/index.md')).readAsString(),
        '[note](../renamed/a.md)',
      );
    },
  );

  test(
    'complex masked inline references block a move instead of leaving stale links',
    () {
      const source =
          '[note](notes/a.md)\n\n[again](notes/a.md) <!-- comment -->';
      expect(
        () => rewriteFolderLinks(source, at('index.md'), at('index.md'), map),
        throwsA(isA<ResourceFailure>()),
      );
    },
  );

  test('reference definitions inside blockquotes are rewritten in place', () {
    const source = '[note][ref]\n\n> [ref]: notes/a.md "title"';
    expect(
      rewriteFolderLinks(source, at('index.md'), at('index.md'), map),
      '[note][ref]\n\n> [ref]: archive/notes/a.md "title"',
    );
  });

  test(
    'a new referencing document after planning aborts the transaction',
    () async {
      await write('notes/a.md', 'original');
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('renamed'),
      );
      await write('new.md', '[note](notes/a.md)');
      await expectLater(
        plan.relocate(DocumentResourceService()),
        throwsA(isA<ResourceConflict>()),
      );
      expect(await File(at('notes/a.md')).readAsString(), 'original');
    },
  );

  test(
    'only actual destinations change; preserve formatting, code, anchors and image titles',
    () {
      final text = '''[**Note**](notes/a.md#part "title")
![Photo](<notes/a.assets/中文%20图.png> "[marker-width=640]")
[![Image](notes/a.assets/x.png)](notes/a.md)
[reference][doc]

[doc]: notes/a.md?view=1#part "label"
`[code](notes/a.md)`
```md
[example](notes/a.md)
```
[web](https://example.com/notes/a.md)
[anchor](#part)
''';
      final result = rewriteFolderLinks(
        text,
        at('index.md'),
        at('index.md'),
        map,
      );
      expect(result, contains('[**Note**](archive/notes/a.md#part "title")'));
      expect(
        result,
        contains(
          '![Photo](<archive/notes/a.assets/中文%20图.png> "[marker-width=640]")'
              .replaceAll('中文', '%E4%B8%AD%E6%96%87')
              .replaceAll('图', '%E5%9B%BE'),
        ),
      );
      expect(
        result,
        contains(
          '[![Image](archive/notes/a.assets/x.png)](archive/notes/a.md)',
        ),
      );
      expect(result, contains('[doc]: archive/notes/a.md?view=1#part "label"'));
      expect(result, contains('`[code](notes/a.md)`'));
      expect(result, contains('```md\n[example](notes/a.md)\n```'));
      expect(result, contains('[web](https://example.com/notes/a.md)'));
      expect(result, contains('[anchor](#part)'));
    },
  );

  test(
    'moving a folder rebases internal/external Markdown links and carries assets unchanged',
    () async {
      await write(
        'notes/a.md',
        '![photo](a.assets/photo.png)\n![shared](../shared.png)\n[home](../index.md)',
      );
      await write('notes/a.assets/photo.png', 'image-fixture');
      await write('notes/a.assets/.marker-resources.json', '{"owner":"a.md"}');
      await write(
        'index.md',
        '[note](notes/a.md#heading)\n![photo](notes/a.assets/photo.png)',
      );
      await write('shared.png', 'shared');
      await Directory(at('archive')).create();
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('archive/notes'),
      );
      expect(plan.references, 2);
      expect(plan.changedDocuments, 2);
      await plan.relocate(DocumentResourceService());
      expect(await Directory(at('notes')).exists(), isFalse);
      expect(
        await File(at('archive/notes/a.md')).readAsString(),
        '![photo](a.assets/photo.png)\n![shared](../../shared.png)\n[home](../../index.md)',
      );
      expect(
        await File(at('index.md')).readAsString(),
        '[note](archive/notes/a.md#heading)\n![photo](archive/notes/a.assets/photo.png)',
      );
      expect(
        await File(at('archive/notes/a.assets/photo.png')).readAsString(),
        'image-fixture',
      );
      expect(
        await File(
          at('archive/notes/a.assets/.marker-resources.json'),
        ).readAsString(),
        '{"owner":"a.md"}',
      );
    },
  );

  for (final afterPublication in [false, true]) {
    test(
      'failed ${afterPublication ? "published" : "staged"} update rolls back folder and all rewritten files',
      () async {
        await write('notes/a.md', '![outside](../shared.png)');
        await write('index.md', '[note](notes/a.md)');
        await Directory(at('archive')).create();
        final plan = await FolderTransaction.prepare(
          root: root.path,
          source: at('notes'),
          target: at('archive/notes'),
        );
        await expectLater(
          plan.relocate(_FailingWriter(afterPublication: afterPublication)),
          throwsA(isA<FileSystemException>()),
        );
        expect(
          await File(at('notes/a.md')).readAsString(),
          '![outside](../shared.png)',
        );
        expect(await File(at('index.md')).readAsString(), '[note](notes/a.md)');
        expect(await Directory(at('archive/notes')).exists(), isFalse);
        expect(
          (await root.list().toList()).any(
            (e) => p.basename(e.path).startsWith('.marker-'),
          ),
          isFalse,
        );
      },
    );
  }

  test(
    'external edits after confirmation abort without moving or overwriting',
    () async {
      await write('notes/a.md', 'original');
      await write('index.md', '[note](notes/a.md)');
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
        target: at('renamed'),
      );
      await write('index.md', 'external change');
      await expectLater(
        plan.relocate(DocumentResourceService()),
        throwsA(isA<ResourceConflict>()),
      );
      expect(await File(at('index.md')).readAsString(), 'external change');
      expect(await File(at('notes/a.md')).exists(), isTrue);
    },
  );

  test(
    'root, descendant, outside destination and existing folder are rejected',
    () async {
      await write('notes/a.md', 'original');
      await Directory(at('existing')).create();
      for (final pair in [
        (root.path, at('new')),
        (at('notes'), at('notes/child')),
        (at('notes'), p.join(root.parent.path, 'outside')),
        (at('notes'), at('existing')),
      ]) {
        await expectLater(
          FolderTransaction.prepare(
            root: root.path,
            source: pair.$1,
            target: pair.$2,
          ),
          throwsA(isA<ResourceFailure>()),
        );
      }
      expect(await File(at('notes/a.md')).readAsString(), 'original');
    },
  );

  test('case-only rename works without replacing another directory', () async {
    await write('Notes/a.md', 'original');
    await write('index.md', '[note](Notes/a.md)');
    final plan = await FolderTransaction.prepare(
      root: root.path,
      source: at('Notes'),
      target: at('notes'),
    );
    await plan.relocate(DocumentResourceService());
    expect(await File(at('notes/a.md')).readAsString(), 'original');
    expect(await File(at('index.md')).readAsString(), '[note](notes/a.md)');
  });

  test('trash failure restores the complete folder', () async {
    await write('notes/a.md', 'original');
    final plan = await FolderTransaction.prepare(
      root: root.path,
      source: at('notes'),
    );
    await expectLater(
      plan.delete(
        (_) async => throw const FileSystemException('Trash unavailable'),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await File(at('notes/a.md')).readAsString(), 'original');
  });

  test(
    'delete removes only selected folder and keeps shared assets and external references',
    () async {
      await write('notes/a.md', 'original');
      await write('index.md', '[note](notes/a.md)');
      await write('shared.png', 'shared');
      final plan = await FolderTransaction.prepare(
        root: root.path,
        source: at('notes'),
      );
      expect(plan.references, 1);
      await plan.delete((path) => Directory(path).delete(recursive: true));
      expect(await Directory(at('notes')).exists(), isFalse);
      expect(await File(at('shared.png')).readAsString(), 'shared');
      expect(await File(at('index.md')).readAsString(), '[note](notes/a.md)');
    },
  );

  test(
    'unsupported HTML and multiline definitions abort before mutation',
    () async {
      await write('notes/a.md', 'original');
      for (final source in [
        '<img src="notes/a.png">',
        '[note][ref]\n\n[ref]:\n  notes/a.md',
      ]) {
        await write('index.md', source);
        await expectLater(
          FolderTransaction.prepare(
            root: root.path,
            source: at('notes'),
            target: at('renamed'),
          ),
          throwsA(isA<ResourceFailure>()),
        );
        expect(await File(at('notes/a.md')).readAsString(), 'original');
      }
    },
  );

  test('HTML in inline code is not treated as a live resource', () {
    const source = '`<img src="notes/a.png">`';
    expect(
      rewriteFolderLinks(source, at('index.md'), at('index.md'), map),
      source,
    );
  });
}
