import 'document_outline.dart';

/// Shared Unicode slug and duplicate suffix rules for checks and navigation.
String headingSlug(String title) => title
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\p{M}_\-\s]', unicode: true), '')
    .replaceAll(RegExp(r'\s'), '-');

Map<String, OutlineHeading> headingAnchors(List<OutlineHeading> headings) {
  final result = <String, OutlineHeading>{};
  for (final heading in headings) {
    final base = headingSlug(heading.title);
    var id = base, suffix = 0;
    while (result.containsKey(id)) {
      id = '$base-${++suffix}';
    }
    result[id] = heading;
  }
  return result;
}

String decodeHeadingFragment(String fragment) {
  try {
    return Uri.decodeComponent(fragment);
  } on FormatException {
    return fragment;
  }
}
