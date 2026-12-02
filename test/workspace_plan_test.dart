import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/workspace_plan.dart';
import 'package:marker/src/folders/document_workspace.dart';
import 'package:marker/src/folders/folder_transaction.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _WriteFailure extends DocumentResourceService {
  bool failed = false;
  @override
  Future<void> updateExistingDocument(
    File file,
    String text,
    String expected,
  ) async {
    await super.updateExistingDocument(file, text, expected);
    if (file.path.endsWith('note.md') && !failed) {
      failed = true;
      throw const FileSystemException('injected publication failure');
    }
  }
}

void main() {
  late Directory root;
  final resources = DocumentResourceService();
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  Future<void> write(String name, String text) async {
    final file = File(path(name));
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }

  setUp(
    () async =>
        root = await Directory.systemTemp.createTemp('marker-workspace-plan-'),
  );
  tearDown(() => root.delete(recursive: true));

  test(
    'scattered resources, attachments, reference definitions and duplicates become portable',
    () async {
      await write('a/flow.png', 'first image');
      await write('b/flow.png', 'second image');
      await write('c/same.png', 'first image');
      await write('附件 资料.pdf', 'pdf');
      await write('other.md', 'other note');
      final absolute = File(path('附件 资料.pdf')).uri.toString();
      final text =
          '# Note\n![A](a/flow.png "marker-width=480")\n![B](b/flow.png)\n![again](a/flow.png)\n![same](c/same.png)\n[file](<$absolute#page=2>)\n[other](other.md#title)\n![ref][photo]\n\n[photo]: a/flow.png "Title"\n\n![web](https://example.com/image.png)\n`![code](missing.png)`\n';
      await write('note.md', text);
      final plan = await WorkspacePlan.prepare(path('note.md'));
      expect(
        plan.issues,
        isEmpty,
        reason: plan.issues
            .map((issue) => "${issue.path}: ${issue.error}")
            .join("\n"),
      );
      expect(plan.files.length, 3);
      expect(plan.duplicates, 3);
      expect(plan.text, contains('assets/flow.png'));
      expect(plan.text, contains('assets/flow-2.png'));
      expect(plan.text, contains('../other.md#title'));
      expect(plan.text, contains('https://example.com/image.png'));
      expect(plan.text, contains('`![code](missing.png)`'));
      expect(plan.text, contains('#page=2'));
      expect(plan.text, isNot(contains(absolute)));
      expect(plan.text, contains('marker-width=480'));
      await plan.commit(resources);
      expect(await File(path('note.md')).exists(), isFalse);
      expect(await File(path('note/note.md')).readAsString(), plan.text);
      expect(await File(path('a/flow.png')).readAsString(), 'first image');
      expect(await File(path('b/flow.png')).readAsString(), 'second image');
      expect(await DocumentWorkspace.isManaged(path('note/note.md')), isTrue);
      expect(
        (await resources.resourceDirectory(path('note/note.md'))).path,
        path('note/assets'),
      );
      expect(
        await Directory(
          path('note/assets'),
        ).list().where((e) => !p.basename(e.path).startsWith('.')).length,
        3,
      );
      // Managed attachments are protected by link references during cleanup.
      expect(await resources.unused(path('note/note.md'), []), isEmpty);
    },
  );

  test('preflight and cancellation do not create or move files', () async {
    await write('note.md', '![missing](lost.png)');
    final plan = await WorkspacePlan.prepare(path('note.md'));
    expect(plan.issues.single.path, path('lost.png'));
    await expectLater(plan.commit(resources), throwsA(isA<StateError>()));
    expect(await File(path('note.md')).readAsString(), '![missing](lost.png)');
    expect(await Directory(path('note')).exists(), isFalse);
    await write('replacement.png', 'found');
    final resolved = await WorkspacePlan.prepare(
      path('note.md'),
      relocated: {path('lost.png'): path('replacement.png')},
    );
    expect(resolved.issues, isEmpty);
    await resolved.commit(resources);
    expect(
      await File(path('note/assets/replacement.png')).readAsString(),
      'found',
    );
  });

  test('existing destination folder is never merged', () async {
    await write('note.md', '# Note');
    await Directory(path('NOTE')).create();
    await expectLater(
      WorkspacePlan.prepare(path('note.md')),
      throwsA(isA<ResourceFailure>()),
    );
    expect(await File(path('note.md')).exists(), isTrue);
    expect(await Directory(path('NOTE')).list().isEmpty, isTrue);
  });

  for (final changeResource in [false, true]) {
    test(
      '${changeResource ? "resource" : "document"} changes after confirmation stop publication',
      () async {
        await write('photo.png', 'image');
        await write('note.md', '![photo](photo.png)');
        final plan = await WorkspacePlan.prepare(path('note.md'));
        await write(changeResource ? 'photo.png' : 'note.md', 'external edit');
        await expectLater(
          plan.commit(resources),
          throwsA(isA<ResourceConflict>()),
        );
        expect(await File(path('note.md')).exists(), isTrue);
        expect(await Directory(path('note')).exists(), isFalse);
      },
    );
  }

  test(
    'failed publication restores the original Markdown and retains source resources',
    () async {
      await write('photo.png', 'image');
      await write('note.md', '![photo](photo.png)');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      await expectLater(
        plan.commit(
          resources,
          afterPublish: () async => throw const FileSystemException('failure'),
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await File(path('note.md')).readAsString(), '![photo](photo.png)');
      expect(await File(path('photo.png')).readAsString(), 'image');
      expect(await Directory(path('note')).exists(), isFalse);
      expect(
        await root
            .list()
            .where((e) => p.basename(e.path).startsWith('.marker-workspace-'))
            .isEmpty,
        isTrue,
      );
    },
  );

  test('an existing same-name document folder is organized in place', () async {
    await write('elsewhere/photo.png', 'image');
    await write(
      'note/note.md',
      '![photo](../elsewhere/photo.png)\n[other](../other.md)',
    );
    await write('other.md', 'other');
    final plan = await WorkspacePlan.prepare(path('note/note.md'));
    expect(plan.inPlace, isTrue);
    await plan.commit(resources);
    expect(
      await File(path('note/note.md')).readAsString(),
      contains('assets/photo.png'),
    );
    expect(await File(path('elsewhere/photo.png')).exists(), isTrue);
    expect(await Directory(path('note/note')).exists(), isFalse);
    final again = await WorkspacePlan.prepare(path('note/note.md'));
    expect(again.copies, 0);
    await again.commit(resources);
    expect(
      await Directory(
        path('note/assets'),
      ).list().where((e) => !p.basename(e.path).startsWith('.')).length,
      1,
    );
  });

  test(
    'in-place failure restores content and removes only newly copied resources',
    () async {
      await write('photo.png', 'image');
      await write('note/note.md', '![photo](../photo.png)');
      await write('note/keep.txt', 'keep');
      final plan = await WorkspacePlan.prepare(path('note/note.md'));
      await expectLater(
        plan.commit(_WriteFailure()),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        await File(path('note/note.md')).readAsString(),
        '![photo](../photo.png)',
      );
      expect(await File(path('note/keep.txt')).readAsString(), 'keep');
      expect(await Directory(path('note/assets')).exists(), isFalse);
      expect(
        await File(path('note/${DocumentWorkspace.markerName}')).exists(),
        isFalse,
      );
    },
  );

  test(
    'rename inside a workspace keeps assets name and updates both owners',
    () async {
      await write('photo.png', 'image');
      await write('note.md', '![photo](photo.png)');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      await plan.commit(resources);
      final rename = await FolderTransaction.prepare(
        root: path('note'),
        source: plan.target,
        target: path('note/renamed.md'),
        documentMode: true,
      );
      await rename.relocate(resources);
      expect(await File(path('note/assets/photo.png')).exists(), isTrue);
      expect(
        await DocumentWorkspace.isManaged(path('note/renamed.md')),
        isTrue,
      );
      expect(
        jsonDecode(
          await File(
            path('note/assets/${DocumentWorkspace.manifestName}'),
          ).readAsString(),
        )['owner'],
        'renamed.md',
      );
    },
  );

  test(
    'unsupported local HTML is blocked rather than silently broken',
    () async {
      await write('photo.png', 'image');
      await write('note.md', '<img src="photo.png">');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      expect(plan.issues, isNotEmpty);
      expect(await Directory(path('note')).exists(), isFalse);
    },
  );
  test(
    'workspace ZIP includes local attachments and portable assets links',
    () async {
      await write('attachment.pdf', 'attachment');
      await write('note.md', '[attachment](attachment.pdf#page=1)');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      await plan.commit(resources);
      final zip = path('note.zip');
      await resources.package(
        text: plan.text,
        sourcePath: plan.target,
        zipPath: zip,
      );
      final archive = ZipDecoder().decodeBytes(await File(zip).readAsBytes());
      final names = archive.files.map((f) => f.name).toList();
      expect(names, contains('note/assets/attachment.pdf'));
      expect(names, contains('note/${DocumentWorkspace.markerName}'));
      final document = archive.files.firstWhere(
        (f) => f.name == 'note/note.md',
      );
      expect(
        utf8.decode(document.content as List<int>),
        contains('assets/attachment.pdf#page=1'),
      );
      expect(await File(path('attachment.pdf')).readAsString(), 'attachment');
    },
  );
  test(
    'absolute encoded images become relative while network HTML stays unchanged',
    () async {
      await write('image #%.png', 'image');
      final uri = File(path('image #%.png')).uri;
      await write(
        'note.md',
        '![image](<${uri.toString()}?v=1#part>)\n<img src="https://example.com/image.png">',
      );
      final plan = await WorkspacePlan.prepare(path('note.md'));
      expect(plan.issues, isEmpty);
      expect(plan.text, contains('assets/image%20%23%25.png?v=1#part'));
      expect(plan.text, contains('<img src="https://example.com/image.png">'));
    },
  );
  test(
    'cancellation after publication returns the document to its original location',
    () async {
      await write('note.md', '# Note');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      final token = ResourceCancellation();
      await expectLater(
        plan.commit(
          resources,
          cancellation: token,
          afterPublish: () async {
            token.cancelled = true;
          },
        ),
        throwsA(isA<ResourceCancelled>()),
      );
      expect(await File(path('note.md')).readAsString(), '# Note');
      expect(await Directory(path('note')).exists(), isFalse);
    },
  );
  test(
    'rollback restores the source without overwriting a concurrently edited project',
    () async {
      await write('note.md', '# Original');
      final plan = await WorkspacePlan.prepare(path('note.md'));
      await expectLater(
        plan.commit(
          resources,
          afterPublish: () async {
            await File(plan.target).writeAsString('# External');
            throw const FileSystemException('failure');
          },
        ),
        throwsA(isA<ResourceFailure>()),
      );
      expect(await File(path('note.md')).readAsString(), '# Original');
      expect(await File(plan.target).readAsString(), '# External');
    },
  );
  test('in-place rollback keeps resources used by a concurrent edit', () async {
    await write('photo.png', 'image');
    await write('note/note.md', '![photo](../photo.png)');
    final plan = await WorkspacePlan.prepare(path('note/note.md'));
    await expectLater(
      plan.commit(
        resources,
        afterPublish: () async {
          await File(
            plan.target,
          ).writeAsString('External ![photo](assets/photo.png)');
          throw const FileSystemException('failure');
        },
      ),
      throwsA(isA<ResourceFailure>()),
    );
    expect(
      await File(plan.target).readAsString(),
      'External ![photo](assets/photo.png)',
    );
    expect(await File(path('note/assets/photo.png')).readAsString(), 'image');
  });
}
