import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _GateWriter extends DocumentResourceService {
  final entered = Completer<void>(), release = Completer<void>();
  int calls = 0;
  @override
  Future<void> atomicWrite(File target, String text) async {
    if (++calls == 1) {
      entered.complete();
      await release.future;
    }
    return super.atomicWrite(target, text);
  }
}

void main() {
  late Directory root;
  late File file;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('marker-write-reliable-');
    file = await File(p.join(root.path, '中文 文档.md')).writeAsString('original');
  });
  tearDown(() => root.delete(recursive: true));
  test(
    'overlapping saves keep independent expectations and reject stale writes',
    () async {
      final service = _GateWriter();
      final first = service.updateExistingDocument(file, 'first', 'original');
      await service.entered.future;
      await service.updateExistingDocument(file, 'second', 'original');
      service.release.complete();
      await expectLater(first, throwsA(isA<ResourceConflict>()));
      expect(await file.readAsString(), 'second');
      await service.updateExistingDocument(file, 'retry', 'second');
      expect(await file.readAsString(), 'retry');
      expect(
        root.listSync().where((entry) => entry.path.endsWith('.tmp')),
        isEmpty,
      );
    },
  );
  test(
    'queued ordinary writes are ordered and errors do not poison later saves',
    () async {
      final service = DocumentResourceService();
      await Future.wait([
        service.atomicWrite(file, 'one'),
        service.atomicWrite(file, 'two'),
        service.atomicWrite(file, 'three'),
      ]);
      expect(await file.readAsString(), 'three');
      final missing = File(p.join(root.path, 'missing', 'note.md'));
      await expectLater(
        service.atomicWrite(missing, 'fail'),
        throwsA(isA<FileSystemException>()),
      );
      await missing.parent.create();
      await service.atomicWrite(missing, 'success');
      expect(await missing.readAsString(), 'success');
    },
  );
  test(
    'deleted files are never resurrected by an existing-document save',
    () async {
      final service = _GateWriter();
      final saving = service.updateExistingDocument(file, 'mine', 'original');
      await service.entered.future;
      await file.delete();
      service.release.complete();
      await expectLater(saving, throwsA(isA<FileSystemException>()));
      expect(await file.exists(), isFalse);
    },
  );
  test(
    'a replaced symbolic link is preserved without touching its target',
    () async {
      final original = File(p.join(root.path, 'elsewhere.md'));
      await original.writeAsString('original');
      final service = _GateWriter();
      final saving = service.updateExistingDocument(file, 'mine', 'original');
      await service.entered.future;
      await file.delete();
      try {
        await Link(file.path).create(original.path);
      } on FileSystemException {
        service.release.complete();
        await expectLater(saving, throwsA(isA<FileSystemException>()));
        return; // Windows runners can lack symbolic-link privileges.
      }
      service.release.complete();
      await expectLater(saving, throwsA(isA<ResourceFailure>()));
      expect(await Link(file.path).exists(), isTrue);
      expect(await original.readAsString(), 'original');
    },
  );
}
