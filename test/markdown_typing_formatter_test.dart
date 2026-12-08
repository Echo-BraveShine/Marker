import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/markdown_typing_formatter.dart';

void main() {
  test(
    'web URL paste wraps selected text and plain paste remains available',
    () {
      const value = TextEditingValue(
        text: 'link [name]',
        selection: TextSelection(baseOffset: 0, extentOffset: 11),
      );
      expect(
        markdownPasteValue(value, 'https://example.com/a?q=1').text,
        r'[link \[name\]](<https://example.com/a?q=1>)',
      );
      expect(
        markdownPasteValue(value, 'https://example.com', smart: false).text,
        'https://example.com',
      );
      expect(markdownPasteValue(value, 'plain text').text, 'plain text');
    },
  );

  const formatter = MarkdownTypingFormatter();
  TextEditingValue type(String text, String key, {int? offset}) {
    final caret = offset ?? text.length;
    return formatter.formatEditUpdate(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: caret),
      ),
      TextEditingValue(
        text: text.replaceRange(caret, caret, key),
        selection: TextSelection.collapsed(offset: caret + key.length),
      ),
    );
  }

  test('lists continue, increment, reset tasks and exit empty markers', () {
    expect(type('- task', '\n').text, '- task\n- ');
    expect(type('9. task', '\n').text, '9. task\n10. ');
    expect(type('  - [x] done', '\n').text, '  - [x] done\n  - [ ] ');
    expect(type('paragraph\n- ', '\n').text, 'paragraph\n');
    expect(type('\n', '\n', offset: 0).text, '\n\n');
    expect(type('```text\n- literal', '\n').text, '```text\n- literal\n');
  });
  test('pairs, selected wrapping and code fences preserve intended caret', () {
    expect(type('', '(').text, '()');
    expect(type('', '(').selection.extentOffset, 1);
    expect(type('()', ')', offset: 1).text, '()');
    expect(type('```dart', '\n').text, '```dart\n\n```');
    expect(type('    code', '\n').text, '    code\n    ');
    final wrapped = formatter.formatEditUpdate(
      const TextEditingValue(
        text: 'word',
        selection: TextSelection(baseOffset: 0, extentOffset: 4),
      ),
      const TextEditingValue(
        text: '[',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    expect(wrapped.text, '[word]');
    expect(
      wrapped.selection,
      const TextSelection(baseOffset: 1, extentOffset: 5),
    );
  });
  test('IME and multi-character paste pass through unchanged', () {
    const old = TextEditingValue(
      text: '',
      selection: TextSelection.collapsed(offset: 0),
    );
    const ime = TextEditingValue(
      text: '(',
      composing: TextRange(start: 0, end: 1),
      selection: TextSelection.collapsed(offset: 1),
    );
    expect(formatter.formatEditUpdate(old, ime), ime);
    expect(type('', '- one\n- two').text, '- one\n- two');
  });
}
