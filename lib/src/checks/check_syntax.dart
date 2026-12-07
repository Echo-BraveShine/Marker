import 'dart:isolate';
import 'package:markdown/markdown.dart' as md;
import '../folders/folder_links.dart';
import '../resources/resource_references.dart';
import '../outline/document_outline.dart';
import '../l10n/message_catalog.dart';
import '../outline/heading_anchors.dart';

class SyntaxIssue {
  const SyntaxIssue(
    this.message,
    this.start,
    this.end,
    this.value, {
    this.warning = false,
  });
  final AppMessage message;
  final int start, end;
  final String value;
  final bool warning;
}

class CheckSyntax {
  const CheckSyntax(this.links, this.anchors, this.issues);
  final List<FolderLink> links;
  final Set<String> anchors;
  final List<SyntaxIssue> issues;
}

Future<CheckSyntax> analyzeCheckSource(String source) =>
    Isolate.run(() => checkSyntax(source));

CheckSyntax checkSyntax(String source) {
  final masked = maskResourceMarkdown(source, maskDefinitions: false);
  // Preserve UTF-16 offsets while hiding inline code and escaped punctuation.
  final chars = masked.split('');
  void hide(int a, int b) {
    for (var i = a; i < b; i++) {
      if (chars[i] != '\n' && chars[i] != '\r') chars[i] = ' ';
    }
  }

  for (var i = 0; i < masked.length; i++) {
    if (masked[i] == r'\' && i + 1 < masked.length) {
      hide(i, i + 2);
      i++;
      continue;
    }
    if (masked[i] != '`') continue;
    var end = i;
    while (end < masked.length && masked[end] == '`') {
      end++;
    }
    final closing = RegExp(
      '(?<!`)`{${end - i}}(?!`)',
    ).firstMatch(masked.substring(end));
    if (closing != null) {
      final stop = end + closing.end;
      hide(i, stop);
      i = stop - 1;
    } else {
      i = end - 1;
    }
  }
  var text = chars.join();
  final issues = <SyntaxIssue>[];
  final document = md.Document(
    encodeHtml: false,
    extensionSet: md.ExtensionSet.gitHubFlavored,
  );
  final nodes = document.parseLines(source.split('\n'));
  String label(String value) {
    final probe = md.Document();
    probe.parseLines(['[$value]: marker-reference']);
    return probe.linkReferences.keys.firstOrNull ?? value.trim().toLowerCase();
  }

  final footnotes = <String, int>{};
  final definitions = RegExp(
    r'^(?: {0,3}>[ \t]?)* {0,3}\[([^\]\r\n]+)\]:[^\r\n]*',
    multiLine: true,
  );
  final refs = <String, int>{};
  for (final match in definitions.allMatches(text)) {
    final name = match[1]!;
    final key = label(name);
    final isFootnote = name.startsWith('^');
    final map = isFootnote ? footnotes : refs;
    if (map.containsKey(key)) {
      issues.add(
        SyntaxIssue(
          isFootnote
              ? AppMessage.checkDuplicateFootnote
              : AppMessage.checkDuplicateDefinition,
          match.start,
          match.end,
          name,
          warning: true,
        ),
      );
    }
    map[key] = match.start;
    // Keep footnote contents inspectable, but not the definition marker.
    if (isFootnote) {
      hide(match.start, match.start + match[0]!.indexOf(']:') + 2);
    } else {
      hide(match.start, match.end);
    }
  }
  text = chars.join();
  for (final match in RegExp(r'(?<!!)\[\^([^\]\r\n]+)\]').allMatches(text)) {
    if (!footnotes.containsKey(label('^${match[1]}'))) {
      issues.add(
        SyntaxIssue(
          AppMessage.checkMissingFootnote,
          match.start,
          match.end,
          match[1]!,
        ),
      );
    }
  }
  // Only explicit/collapsed references are unambiguous; [ordinary prose] is valid.
  for (final match in RegExp(
    r'!?\[([^\]\r\n]+)\]\[([^\]\r\n]*)\]',
  ).allMatches(text)) {
    final name = match[2]!.isEmpty ? match[1]! : match[2]!;
    if (!document.linkReferences.containsKey(label(name))) {
      issues.add(
        SyntaxIssue(
          AppMessage.checkMissingDefinition,
          match.start,
          match.end,
          name,
        ),
      );
    }
  }
  final headings = documentOutline(source);
  final seen = <String>{};
  for (final h in headings) {
    final id = headingSlug(h.title);
    if (!seen.add(id)) {
      issues.add(
        SyntaxIssue(
          AppMessage.checkDuplicateHeading,
          h.offset,
          h.offset + source.substring(h.offset).split('\n').first.length,
          h.title,
          warning: true,
        ),
      );
    }
  }
  final anchors = headingAnchors(headings).keys.toSet();
  void visit(md.Node node) {
    if (node is! md.Element) return;
    final id = node.attributes['id'];
    if (id != null && !RegExp(r'^h[1-6]$').hasMatch(node.tag)) anchors.add(id);
    for (final child in node.children ?? <md.Node>[]) {
      visit(child);
    }
  }

  for (final node in nodes) {
    visit(node);
  }
  return CheckSyntax(folderLinks(source), anchors, issues);
}
