import 'package:flutter/widgets.dart';

typedef EditorSearchHit = ({int start, int end, List<String?> groups});
typedef EditorSearchRequest = ({
  String text,
  String query,
  bool caseSensitive,
  bool regex,
  bool wholeWord,
});
final _wordCharacter = RegExp(r'[\p{L}\p{N}\p{M}_]', unicode: true);

List<EditorSearchHit> searchEditor(EditorSearchRequest request) {
  if (request.query.isEmpty) return const [];
  final pattern = RegExp(
    request.regex ? request.query : RegExp.escape(request.query),
    caseSensitive: request.caseSensitive,
    multiLine: true,
    unicode: true,
  );
  bool wordAt(int offset) {
    if (offset < 0 || offset >= request.text.length) return false;
    var start = offset, end = offset + 1;
    final unit = request.text.codeUnitAt(offset);
    if (unit >= 0xdc00 && unit <= 0xdfff && offset > 0) start--;
    if (unit >= 0xd800 && unit <= 0xdbff && end < request.text.length) end++;
    return _wordCharacter.hasMatch(request.text.substring(start, end));
  }

  return [
    for (final match in pattern.allMatches(request.text))
      if (match.end > match.start &&
          (!request.wholeWord ||
              (!wordAt(match.start - 1) && !wordAt(match.end))))
        (
          start: match.start,
          end: match.end,
          groups: [for (var i = 0; i <= match.groupCount; i++) match.group(i)],
        ),
  ];
}

List<TextRange> findEditorMatches(
  String text,
  String query, {
  bool caseSensitive = false,
  bool regex = false,
  bool wholeWord = false,
}) => [
  for (final hit in searchEditor((
    text: text,
    query: query,
    caseSensitive: caseSensitive,
    regex: regex,
    wholeWord: wholeWord,
  )))
    TextRange(start: hit.start, end: hit.end),
];

String editorReplacement(
  EditorSearchHit hit,
  String replacement, {
  required bool regex,
}) {
  if (!regex) return replacement;
  return replacement.replaceAllMapped(RegExp(r'\$(\$|\d{1,2})'), (match) {
    if (match[1] == r'$') return r'$';
    final group = int.parse(match[1]!);
    return group < hit.groups.length ? hit.groups[group] ?? '' : match[0]!;
  });
}

TextEditingValue applyEditorReplacements(
  TextEditingValue value,
  List<EditorSearchHit> hits,
  String replacement, {
  bool regex = false,
}) {
  if (hits.isEmpty) return value;
  final output = StringBuffer();
  var cursor = 0;
  for (final hit in hits) {
    output.write(value.text.substring(cursor, hit.start));
    output.write(editorReplacement(hit, replacement, regex: regex));
    cursor = hit.end;
  }
  output.write(value.text.substring(cursor));
  return TextEditingValue(
    text: output.toString(),
    selection: TextSelection.collapsed(
      offset:
          hits.first.start +
          editorReplacement(hits.first, replacement, regex: regex).length,
    ),
  );
}

TextEditingValue replaceEditorMatches(
  TextEditingValue value,
  String query,
  String replacement, {
  bool caseSensitive = false,
  bool regex = false,
  bool wholeWord = false,
}) => applyEditorReplacements(
  value,
  searchEditor((
    text: value.text,
    query: query,
    caseSensitive: caseSensitive,
    regex: regex,
    wholeWord: wholeWord,
  )),
  replacement,
  regex: regex,
);
