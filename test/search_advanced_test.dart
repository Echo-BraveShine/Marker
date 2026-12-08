import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/providers/editor_search_provider.dart';

void main() {
  test(
    'literal, Unicode whole-word and regex captures share matching semantics',
    () {
      expect(findEditorMatches('[x] [X]', '[x]').length, 2);
      expect(
        findEditorMatches(
          'cat cats cat_ 中文 中文文档',
          'cat',
          wholeWord: true,
        ).length,
        1,
      );
      expect(findEditorMatches('中文 中文文档', '中文', wholeWord: true).length, 1);
      final result = replaceEditorMatches(
        const TextEditingValue(text: 'one=12 two=34'),
        r'(\w+)=(\d+)',
        r'$2:$1 $$',
        regex: true,
      );
      expect(result.text, '12:one \$ 34:two \$');
      expect(findEditorMatches('abc', r'^|$', regex: true), isEmpty);
      expect(
        () => findEditorMatches('abc', '[', regex: true),
        throwsFormatException,
      );
    },
  );
  test(
    'asynchronous regex results and invalid patterns complete safely',
    () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      const request = (
        text: 'A1 B22',
        query: r'([A-Z])(\d+)',
        caseSensitive: true,
        regex: true,
        wholeWord: false,
      );
      final listening = c.listen(
        editorSearchResultsProvider(request),
        (_, _) {},
      );
      addTearDown(listening.close);
      final hits = await c.read(editorSearchResultsProvider(request).future);
      expect(hits.length, 2);
      expect(hits.last.groups, ['B22', 'B', '22']);
      final invalid = (
        text: 'x',
        query: '[',
        caseSensitive: false,
        regex: true,
        wholeWord: false,
      );
      final invalidListener = c.listen(
        editorSearchResultsProvider(invalid),
        (_, _) {},
      );
      addTearDown(invalidListener.close);
      await expectLater(
        c.read(
          editorSearchResultsProvider((
            text: 'x',
            query: '[',
            caseSensitive: false,
            regex: true,
            wholeWord: false,
          )).future,
        ),
        throwsFormatException,
      );
    },
  );
}
