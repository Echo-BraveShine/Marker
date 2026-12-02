import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/folder_provider.dart';
import 'package:marker/src/mobile/mobile_path_restore.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory temporary;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temporary = await Directory.systemTemp.createTemp('marker-mobile-folder-');
  });
  tearDown(() => temporary.delete(recursive: true));
  ProviderContainer container(String root) => ProviderContainer(
    overrides: [mobileDocumentsRootProvider.overrideWith((ref) async => root)],
  );
  test('nested folder restores inside a changed sandbox root', () async {
    final old = p.join(temporary.path, 'old-documents');
    final next = p.join(temporary.path, 'new-documents');
    final relative = p.join('Marker Examples', '中文 笔记');
    await Directory(p.join(old, relative)).create(recursive: true);
    final first = container(old);
    await first.read(folderRootProvider.future);
    await first
        .read(folderRootProvider.notifier)
        .open(p.join(old, relative), internal: true);
    first.dispose();
    await Directory(old).rename(next);
    final restored = container(next);
    addTearDown(restored.dispose);
    expect(
      await restored.read(folderRootProvider.future),
      p.join(next, relative),
    );
    await restored.read(folderRootProvider.notifier).close();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'folderWorkspaceRelativeRoot',
      ),
      isNull,
    );
  });
  test(
    'missing saved subfolder does not silently become app documents root',
    () async {
      final root = p.join(temporary.path, 'documents');
      await Directory(root).create();
      SharedPreferences.setMockInitialValues({
        'folderWorkspaceInternal': true,
        'folderWorkspaceRelativeRoot': 'missing',
      });
      final restored = container(root);
      addTearDown(restored.dispose);
      expect(
        await restored.read(folderRootProvider.future),
        p.join(root, 'missing'),
      );
    },
  );
  test('invalid relative folder cannot escape the app container', () async {
    final root = p.join(temporary.path, 'documents');
    SharedPreferences.setMockInitialValues({
      'folderWorkspaceInternal': true,
      'folderWorkspaceRelativeRoot': p.join('..', 'outside'),
    });
    final restored = container(root);
    addTearDown(restored.dispose);
    expect(await restored.read(folderRootProvider.future), isNull);
    await expectLater(
      restored
          .read(folderRootProvider.notifier)
          .open(temporary.path, internal: true),
      throwsA(isA<FileSystemException>()),
    );
  });
  test('old internal root preference still restores safely', () async {
    SharedPreferences.setMockInitialValues({'folderWorkspaceInternal': true});
    final restored = container(temporary.path);
    addTearDown(restored.dispose);
    expect(await restored.read(folderRootProvider.future), temporary.path);
  });
}
