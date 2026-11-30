import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/outline/document_outline.dart';

void main() {
  test(
    'Markdown heading levels and inline formatting retain source offsets',
    () {
      const source =
          '# **Title**\n\n## [Link](https://example.com)\n\n###### 六级\n';
      final outline = documentOutline(source);
      expect(outline.map((h) => h.title), ['Title', 'Link', '六级']);
      expect(outline.map((h) => h.level), [1, 2, 6]);
      expect(outline.map((h) => h.line), [0, 2, 4]);
      expect(outline.last.offset, source.indexOf('######'));
    },
  );
  test(
    'fences, comments, indented code and quoted headings are not document sections',
    () {
      const source =
          '```md\n# code\n```\n\n    # indented\n\n<!--\n# comment\n-->\n\n> # quote\n\n# real\n';
      expect(documentOutline(source).map((h) => h.title), ['real']);
    },
  );
  test('multiline Setext, duplicate headings and CRLF are located exactly', () {
    const source = 'First\r\nsecond\r\n===\r\n\r\n## Same\r\n\r\n## Same';
    final outline = documentOutline(source);
    expect(outline.length, 3);
    expect(outline.first.line, 0);
    expect(outline.first.level, 1);
    expect(outline[1].offset, source.indexOf('## Same'));
    expect(outline[2].offset, source.lastIndexOf('## Same'));
  });
}
