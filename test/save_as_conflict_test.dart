import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/resources/resource_service.dart';
import 'package:path/path.dart' as p;

class _ScanGate extends DocumentResourceService {
  final entered = Completer<void>(), resume = Completer<void>();
  @override
  Future<ResourceInventory> scan(String text, String? path) async {
    if (!entered.isCompleted) {
      entered.complete();
      await resume.future;
    }
    return super.scan(text, path);
  }
}

void main() {
  for (final scenario in ['modified', 'deleted', 'appeared']) {
    test(
      'save-as protects target that was $scenario during resource staging',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'marker-copy-conflict-',
        );
        addTearDown(() => root.delete(recursive: true));
        final source = await File(
          p.join(root.path, 'source.md'),
        ).writeAsString('source');
        final target = File(p.join(root.path, 'copy.md'));
        if (scenario != 'appeared') await target.writeAsString('old target');
        final service = _ScanGate();
        final copying = service.saveCopy(
          text: 'copied text',
          sourcePath: source.path,
          targetPath: target.path,
        );
        await service.entered.future;
        if (scenario == 'deleted') {
          await target.delete();
        } else {
          await target.writeAsString('external content');
        }
        service.resume.complete();
        await expectLater(
          copying,
          throwsA(anyOf(isA<ResourceConflict>(), isA<FileSystemException>())),
        );
        expect(await source.readAsString(), 'source');
        if (scenario == 'deleted') {
          expect(await target.exists(), isFalse);
        } else {
          expect(await target.readAsString(), 'external content');
        }
        expect(
          root.listSync().whereType<Directory>().where(
            (dir) => p.basename(dir.path).startsWith('.marker-copy-'),
          ),
          isEmpty,
        );
      },
    );
  }
}
