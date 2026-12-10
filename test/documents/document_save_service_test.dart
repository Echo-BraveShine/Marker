import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:marker/src/documents/document_save_service.dart';
import 'package:marker/src/resources/resource_service.dart';

void main() {
  late Directory root;
  late DocumentSaveService service;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('marker-save-plan-');
    service = DocumentSaveService(DocumentResourceService());
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'preparing a new document does not create it; commit uses captured text',
    () async {
      final target = p.join(root.path, '中文 #%.md');
      final plan = await service.prepare(
        text: '# Snapshot',
        sourcePath: null,
        targetPath: target,
      );
      expect(await File(target).exists(), isFalse);
      expect(plan.needsCollection, isFalse);
      expect(plan.copying, isFalse);
      await service.commit(plan);
      expect(await File(target).readAsString(), '# Snapshot');
    },
  );

  test(
    'save-as collects images into assets and preserves the original',
    () async {
      final source = File(p.join(root.path, 'original.md'));
      await source.writeAsString('original');
      final image = File(p.join(root.path, '中文 图.png'));
      await image.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
        ),
      );
      final destination = await Directory(p.join(root.path, 'copy')).create();
      final target = p.join(destination.path, 'copy.md');
      final plan = await service.prepare(
        text: '![图](<中文 图.png>)',
        sourcePath: source.path,
        targetPath: target,
      );
      expect(plan.copying, isTrue);
      expect(plan.needsCollection, isTrue);
      expect(await File(target).exists(), isFalse);
      final result = await service.commit(plan);
      expect(result.text, contains('assets/'));
      expect(await File(target).readAsString(), result.text);
      expect(await source.readAsString(), 'original');
      expect(await image.exists(), isTrue);
      expect(
        await Directory(p.join(destination.path, 'assets')).exists(),
        isTrue,
      );
    },
  );

  test('missing images fail without writing a partial copy', () async {
    final target = p.join(root.path, 'copy.md');
    final plan = await service.prepare(
      text: '![missing](missing.png)',
      sourcePath: null,
      targetPath: target,
    );
    expect(plan.inventory!.unresolved, isNotEmpty);
    await expectLater(service.commit(plan), throwsA(isA<ResourceFailure>()));
    expect(await File(target).exists(), isFalse);
  });

  test(
    'cancelling a prepared plain document leaves the destination intact',
    () async {
      final target = File(p.join(root.path, 'note.md'));
      await target.writeAsString('keep');
      final plan = await service.prepare(
        text: 'replacement',
        sourcePath: target.path,
        targetPath: target.path,
      );
      await expectLater(
        service.commit(
          plan,
          cancellation: ResourceCancellation()..cancelled = true,
        ),
        throwsA(isA<ResourceCancelled>()),
      );
      expect(await target.readAsString(), 'keep');
    },
  );
}
