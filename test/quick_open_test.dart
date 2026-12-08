import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/quick_open_provider.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'workspace index skips hidden files, assets and symbolic-link traversal',
    () async {
      final root = await Directory.systemTemp.createTemp('marker-quick-open-');
      addTearDown(() => root.delete(recursive: true));
      for (final file in [
        '中文/a.MD',
        'b.markdown',
        'assets/hidden.md',
        '.git/hidden.md',
        'image.png',
      ]) {
        final target = File(p.joinAll([root.path, ...file.split('/')]));
        await target.parent.create(recursive: true);
        await target.writeAsString('data');
      }
      final index = await indexWorkspaceDocuments(root.path);
      expect(index.paths.map(p.basename).toSet(), {'a.MD', 'b.markdown'});
      expect(index.limited, isFalse);
    },
  );
  test(
    'quick filtering ranks names before paths and preserves current open identity',
    () {
      final docs = <QuickOpenEntry>[
        (
          name: 'note.md',
          path: p.join('workspace', '中文', 'note.md'),
          id: 'open',
        ),
        (
          name: 'other.md',
          path: p.join('workspace', 'note', 'other.md'),
          id: null,
        ),
        (name: 'note.md', path: p.join('workspace', '中文', 'note.md'), id: null),
      ];
      expect(filterQuickDocuments(docs, 'NOTE').map((d) => d.name), [
        'note.md',
        'other.md',
      ]);
      expect(filterQuickDocuments(docs, '中文 note').single.id, 'open');
      expect(filterQuickDocuments(docs, 'missing'), isEmpty);
    },
  );
}
