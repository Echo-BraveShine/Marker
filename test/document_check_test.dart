import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:marker/src/checks/document_check.dart';
import 'package:marker/src/checks/check_syntax.dart';
import 'package:marker/src/l10n/message_catalog.dart';
import 'package:marker/src/export/document_html.dart';

void main() {
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('marker-check-');
  });
  tearDown(() => root.delete(recursive: true));
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  Future<CheckReport> scan(String text, {String? documentPath}) =>
      const DocumentChecker().scan(
        CheckRequest(
          documents: [
            CheckDocument(
              'note',
              'note.md',
              text,
              documentPath ?? path('note.md'),
            ),
          ],
        ),
      );

  test(
    'local resources and encoded links retain exact source positions',
    () async {
      await File(path('中文 空格.png')).writeAsString('image');
      final report = await scan(
        '![ok](中文%20空格.png)\n![bad](lost.png)\n[file](missing.pdf)\n![web](https://no-network.invalid/a.png)',
      );
      expect(report.issues.map((i) => i.message), [
        AppMessage.checkMissingFile,
        AppMessage.checkMissingFile,
      ]);
      for (final issue in report.issues) {
        expect(
          issue.document.text.substring(issue.start, issue.end),
          issue.value,
        );
        expect(issue.repairable, isTrue);
      }
      expect(report.issues.first.line, 2);
    },
  );
  test(
    'code fences, inline code, escaped references and HTML are ignored',
    () async {
      final report = await scan('''```md
![x](missing.png)
[x][absent]
[^missing]
```
`![x](missing.png) [x][absent] [^missing]`
\\[x][absent]
<div>
![x](missing.png)
</div>
''');
      expect(report.issues, isEmpty);
    },
  );
  test(
    'explicit references and footnotes report missing and duplicate definitions',
    () {
      final parsed = checkSyntax(
        '[a][none]\n[b][]\n[^lost]\n[^ok]\n\n[good]: https://example.com\n[GOOD]: https://example.com\n[^ok]: First\n[^ok]: Second\n[ordinary prose]',
      );
      expect(
        parsed.issues.where(
          (i) => i.message == AppMessage.checkMissingDefinition,
        ),
        hasLength(2),
      );
      expect(
        parsed.issues.where(
          (i) => i.message == AppMessage.checkMissingFootnote,
        ),
        hasLength(1),
      );
      expect(
        parsed.issues.where(
          (i) => i.message == AppMessage.checkDuplicateFootnote,
        ),
        hasLength(1),
      );
      expect(
        parsed.issues.where(
          (i) => i.message == AppMessage.checkDuplicateDefinition,
        ),
        hasLength(1),
      );
    },
  );
  test(
    'headings, duplicate suffixes and encoded cross-document fragments agree',
    () async {
      await File(path('target.md')).writeAsString('# 中文 标题\n# 中文 标题\n');
      final report = await scan(
        '# Local title\n[ok](#local-title)\n[bad](#absent)\n[other](target.md#%E4%B8%AD%E6%96%87-%E6%A0%87%E9%A2%98-1)',
      );
      expect(
        report.issues,
        hasLength(1),
        reason: report.issues
            .map((i) => '${i.message}: ${i.value}')
            .join(' | '),
      );
      expect(report.issues.single.message, AppMessage.checkMissingAnchor);
      final exported = parseExportMarkup('# 中文 标题\n# 中文 标题').body;
      expect(exported, contains('id="中文-标题"'));
      expect(exported, contains('id="中文-标题-1"'));
    },
  );
  test('workspace uses unsaved buffers and skips hidden directories', () async {
    await File(path('a.md')).writeAsString('# Old');
    await File(path('b.md')).writeAsString('[link](a.md#new)');
    await Directory(path('.hidden')).create();
    await File(path('.hidden/skip.md')).writeAsString('![x](lost.png)');
    final report = await const DocumentChecker().scan(
      CheckRequest(
        root: root.path,
        documents: [CheckDocument('a', 'a.md', '# New', path('a.md'))],
      ),
    );
    expect(report.documents, hasLength(2));
    expect(report.issues, isEmpty);
    expect(await File(path('a.md')).readAsString(), '# Old');
  });
  test(
    'draft relative links are uncertain rather than falsely missing',
    () async {
      final report = await const DocumentChecker().scan(
        const CheckRequest(
          documents: [
            CheckDocument('draft', 'Untitled.md', '![x](relative.png)', null),
          ],
        ),
      );
      expect(report.issues.single.message, AppMessage.checkNeedsLocation);
      expect(report.issues.single.severity, CheckSeverity.uncertain);
    },
  );
  test('unreadable Markdown and cancellation do not mutate files', () async {
    await File(path('bad.md')).writeAsBytes([0xff, 0xfe]);
    final report = await const DocumentChecker().scan(
      CheckRequest(root: root.path, documents: []),
    );
    expect(report.issues.single.severity, CheckSeverity.uncertain);
    await expectLater(
      const DocumentChecker().scan(
        CheckRequest(root: root.path, documents: []),
        cancelled: () => true,
      ),
      throwsA(isA<CheckCancelled>()),
    );
    expect(await File(path('bad.md')).readAsBytes(), [0xff, 0xfe]);
  });
  test(
    'cross-document anchors prefer open buffers outside the scan scope',
    () async {
      await File(path('other.md')).writeAsString('# Disk');
      final report = await const DocumentChecker().scan(
        CheckRequest(
          documents: [
            CheckDocument(
              'a',
              'a.md',
              '[other](other.md#unsaved)',
              path('a.md'),
            ),
          ],
          buffers: [
            CheckDocument('b', 'other.md', '# Unsaved', path('other.md')),
          ],
        ),
      );
      expect(report.issues, isEmpty);
      expect(report.documents, hasLength(1));
    },
  );
  test(
    'oversized workspace documents produce an incomplete check warning',
    () async {
      final file = await File(path('huge.md')).open(mode: FileMode.write);
      await file.truncate(DocumentChecker.maxBytes + 1);
      await file.close();
      final report = await const DocumentChecker().scan(
        CheckRequest(root: root.path, documents: []),
      );
      expect(report.issues.single.message, AppMessage.checkLimit);
      expect(report.issues.single.severity, CheckSeverity.uncertain);
    },
  );
  test(
    'unopened document requests reread disk without adding editor buffers',
    () async {
      final document = File(path('unopened.md'));
      await document.writeAsString('[old](missing.pdf)');
      final request = CheckRequest(documents: [], paths: [document.path]);
      final checker = const DocumentChecker();
      expect(
        (await checker.scan(request)).issues.single.message,
        AppMessage.checkMissingFile,
      );
      await document.writeAsString('# Updated');
      final report = await checker.scan(request);
      expect(report.issues, isEmpty);
      expect(report.documents.single.text, '# Updated');
      expect(request.documents, isEmpty);
    },
  );
  test('entity and colored headings share export anchor rules', () async {
    const source =
        '# A &amp; B\n# <span style="color:#23B9B0">Color</span>\n[one](#a--b)\n[two](#color)';
    final report = await scan(source);
    expect(
      report.issues,
      isEmpty,
      reason: report.issues.map((i) => i.value).join(', '),
    );
    final html = parseExportMarkup(source).body;
    expect(html, contains('id="a--b"'));
    expect(html, contains('id="color"'));
  });
  test('symlink directories do not expand the scan scope', () async {
    if (Platform.isWindows) return;
    final external = await Directory.systemTemp.createTemp(
      'marker-check-external-',
    );
    try {
      await File(
        p.join(external.path, 'outside.md'),
      ).writeAsString('![x](missing.png)');
      await Link(path('external')).create(external.path);
      final report = await const DocumentChecker().scan(
        CheckRequest(root: root.path, documents: []),
      );
      expect(report.documents, isEmpty);
    } finally {
      await external.delete(recursive: true);
    }
  });
}
