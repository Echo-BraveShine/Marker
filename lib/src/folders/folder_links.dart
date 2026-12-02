import 'dart:convert';
import 'dart:io';
import 'package:markdown/markdown.dart' as md;
import 'package:path/path.dart' as p;
import '../resources/resource_references.dart';
import '../resources/resource_service.dart';
import '../l10n/message_catalog.dart';

final _definitions = RegExp(
  r'^(?: {0,3}>[ \t]?)* {0,3}\[([^\]\r\n]+)\]:[ \t]*(?:<([^>\r\n]+)>|([^\s]+))',
  multiLine: true,
);
String _label(String label) {
  // Let the Markdown parser apply CommonMark Unicode case folding itself.
  final document = md.Document();
  document.parseLines(['[$label]: marker-reference']);
  return document.linkReferences.keys.firstOrNull ?? label.trim().toLowerCase();
}

typedef FolderLink = ({int start, int end, String source});

/// Destination-only edits preserve labels, image sizing, titles and code.
List<FolderLink> folderLinks(String source) {
  final found = <FolderLink>[];
  final expected = <String>[];
  final links = _Links(found, source)..expected = expected;
  final images = _Images(found, source)..expected = expected;
  final document = md.Document(
    encodeHtml: false,
    extensionSet: md.ExtensionSet.gitHubFlavored,
    inlineSyntaxes: [links, images],
  );
  document.parseLines(const LineSplitter().convert(source));
  links.expected = null;
  images.expected = null;
  found.clear();
  final masked = maskResourceMarkdown(source, maskDefinitions: false);
  md.InlineParser(masked, document).parse();
  final tracked = <String, int>{};
  for (final link in found) {
    tracked[link.source] = (tracked[link.source] ?? 0) + 1;
  }
  for (final source in expected) {
    final count = tracked[source] ?? 0;
    if (count > 0) {
      tracked[source] = count - 1;
    } else {
      // A live inline destination was masked by a complex block/comment.
      // Flag it instead of silently leaving a broken reference behind.
      found.add((start: -1, end: -1, source: source));
    }
  }
  for (final match in _definitions.allMatches(masked)) {
    if (match[1]!.startsWith('^')) continue;
    final value = match[2] ?? match[3]!;
    final offset = match[0]!.indexOf(']:') + 2;
    final start = match.start + match[0]!.indexOf(value, offset);
    found.add((start: start, end: start + value.length, source: value));
  }
  found.sort((a, b) => a.start.compareTo(b.start));
  return found;
}

void _record(
  List<FolderLink> found,
  String original,
  int closing,
  int end,
  String? source,
) {
  if (source == null ||
      closing + 1 >= original.length ||
      original[closing + 1] != '(') {
    return;
  }
  var start = closing + 2;
  while (start < end && RegExp(r'\s').hasMatch(original[start])) {
    start++;
  }
  if (start >= end) return;
  var stop = start;
  if (original[start] == '<') {
    start++;
    stop = original.indexOf('>', start);
    if (stop < start || stop > end) return;
  } else {
    var depth = 0;
    while (stop < end) {
      final char = original[stop];
      if (char == r'\' && stop + 1 < end) {
        stop += 2;
        continue;
      }
      if (char == '(') depth++;
      if (char == ')') {
        if (depth == 0) break;
        depth--;
      }
      if (RegExp(r'\s').hasMatch(char)) break;
      stop++;
    }
  }
  if (stop > start) found.add((start: start, end: stop, source: source));
}

class _Links extends md.LinkSyntax {
  _Links(this.found, this.original);
  final List<FolderLink> found;
  final String original;
  List<String>? expected;
  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    covariant md.SimpleDelimiter opener,
    md.Delimiter? closer, {
    String? tag,
    required List<md.Node> Function() getChildren,
  }) {
    final closing = parser.pos;
    final nodes = super
        .close(parser, opener, closer, tag: tag, getChildren: getChildren)
        ?.toList();
    for (final node in nodes ?? <md.Node>[]) {
      if (node is md.Element && node.tag == 'a') {
        if (closing + 1 < parser.source.length &&
            parser.source[closing + 1] == '(') {
          expected?.add(node.attributes['href']!);
        }
        _record(
          found,
          original,
          closing,
          parser.pos + 1,
          node.attributes['href'],
        );
      }
    }
    return nodes;
  }
}

class _Images extends md.ImageSyntax {
  _Images(this.found, this.original);
  final List<FolderLink> found;
  final String original;
  List<String>? expected;
  @override
  Iterable<md.Node>? close(
    md.InlineParser parser,
    covariant md.SimpleDelimiter opener,
    md.Delimiter? closer, {
    String? tag,
    required List<md.Node> Function() getChildren,
  }) {
    final closing = parser.pos;
    final nodes = super
        .close(parser, opener, closer, tag: tag, getChildren: getChildren)
        ?.toList();
    for (final node in nodes ?? <md.Node>[]) {
      if (node is md.Element && node.tag == 'img') {
        if (closing + 1 < parser.source.length &&
            parser.source[closing + 1] == '(') {
          expected?.add(node.attributes['src']!);
        }
        _record(
          found,
          original,
          closing,
          parser.pos + 1,
          node.attributes['src'],
        );
      }
    }
    return nodes;
  }
}

String? folderLocalTarget(String value, String document) {
  if (value.isEmpty || value.startsWith('#') || value.startsWith('//')) {
    return null;
  }
  try {
    final uri = resolveResourceUri(value, document, preserveDecorations: true);
    if (uri.scheme != 'file') return null;
    return p.normalize(
      File.fromUri(Uri(scheme: 'file', host: uri.host, path: uri.path)).path,
    );
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}

/// HTML is not rewritten as Markdown: flag local destinations for explicit repair.
List<String> folderLocalHtmlReferences(String text, String document) {
  final masked = _withoutInlineCode(
    maskResourceMarkdown(text, maskHtml: false, maskDefinitions: false),
  );
  final result = <String>[];
  for (final tag in RegExp(
    r'<(?:img|a|source|video|audio|object|embed|iframe)\b[^>]*>',
    caseSensitive: false,
  ).allMatches(masked)) {
    for (final attribute in RegExp(
      r'''(?:src|href|poster|data)\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).allMatches(tag[0]!)) {
      final value = attribute[1]!;
      if (folderLocalTarget(value, document) != null) result.add(value);
    }
  }
  return result;
}

String rewriteFolderLinks(
  String text,
  String document,
  String targetDocument,
  String Function(String) mapPath, {
  Set<String> relativeTargets = const {},
}) {
  String replacement(String source) {
    final old = folderLocalTarget(source, document);
    if (old == null) return source;
    final target = mapPath(old);
    final forceRelative = relativeTargets.contains(old);
    if (target == old && document == targetDocument && !forceRelative) {
      return source;
    }
    final uri = Uri.tryParse(source);
    final absolute =
        uri?.scheme == 'file' ||
        p.isAbsolute(source) ||
        RegExp(r'^[A-Za-z]:[\\/]').hasMatch(source);
    if (absolute && target == old && !forceRelative) return source;
    final path = absolute && !forceRelative
        ? File(target).uri.toString()
        : resourceReference(target, targetDocument);
    return '$path${uri?.hasQuery == true ? '?${uri!.query}' : ''}${uri?.hasFragment == true ? '#${uri!.fragment}' : ''}';
  }

  final referenceDocument = md.Document(
    encodeHtml: false,
    extensionSet: md.ExtensionSet.gitHubFlavored,
  );
  referenceDocument.parseLines(const LineSplitter().convert(text));
  final definitions = <String, String>{
    for (final match in _definitions.allMatches(
      maskResourceMarkdown(text, maskDefinitions: false),
    ))
      _label(match[1]!): match[2] ?? match[3]!,
  };
  for (final entry in referenceDocument.linkReferences.entries) {
    final parsed = entry.value.destination;
    final tracked = definitions[_label(entry.key)];
    if ((tracked == null ||
            folderLocalTarget(tracked, document) !=
                folderLocalTarget(parsed, document)) &&
        replacement(parsed) != parsed) {
      throw const ResourceFailure.localized(
        AppMessage.folderUnsupportedReferences,
      );
    }
  }
  // Do not silently break HTML/custom references that cannot be safely edited.
  final html = _withoutInlineCode(
    maskResourceMarkdown(text, maskHtml: false, maskDefinitions: false),
  );
  final unsupported = RegExp(
    r'''(?:src|href)\s*=\s*["']([^"']+)["']|<(file:[^>]+)>''',
    caseSensitive: false,
  );
  final trackedLinks = folderLinks(text);
  for (final match in unsupported.allMatches(html)) {
    final value = match[1] ?? match[2]!;
    final valueStart = match.start + match[0]!.indexOf(value);
    if (trackedLinks.any(
      (link) =>
          link.start >= 0 &&
          valueStart >= link.start &&
          valueStart + value.length <= link.end,
    )) {
      continue;
    }
    if (replacement(value) != value) {
      throw const ResourceFailure.localized(
        AppMessage.folderUnsupportedReferences,
      );
    }
  }
  var result = text;
  for (final link in trackedLinks.reversed) {
    final updated = replacement(link.source);
    if (link.start < 0 && updated != link.source) {
      throw const ResourceFailure.localized(
        AppMessage.folderUnsupportedReferences,
      );
    }
    if (link.start >= 0 && updated != link.source) {
      result = result.replaceRange(link.start, link.end, updated);
    }
  }
  return result;
}

class _CodeRanges extends md.CodeSyntax {
  _CodeRanges(this.ranges);
  final List<({int start, int end})> ranges;
  @override
  bool onMatch(md.InlineParser parser, Match match) {
    ranges.add((start: parser.pos, end: parser.pos + match[0]!.length));
    return super.onMatch(parser, match);
  }
}

String _withoutInlineCode(String source) {
  final ranges = <({int start, int end})>[];
  md.InlineParser(
    source,
    md.Document(inlineSyntaxes: [_CodeRanges(ranges)]),
  ).parse();
  var result = source;
  for (final range in ranges.reversed) {
    result = result.replaceRange(
      range.start,
      range.end,
      source
          .substring(range.start, range.end)
          .replaceAll(RegExp(r'[^\r\n]'), ' '),
    );
  }
  return result;
}
