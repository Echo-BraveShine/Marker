final _widthTag = RegExp(r'(?:^|\s)\[marker-width=(\d+)\]');
int? imageDisplayWidth(String? title) {
  final width = int.tryParse(_widthTag.firstMatch(title ?? '')?[1] ?? '');
  return width != null && width >= 80 && width <= 4096 ? width : null;
}

String? imageWidthTitle(String? title, int? width) {
  if (width != null && (width < 80 || width > 4096)) {
    throw ArgumentError('Image width must be 80–4096 pixels');
  }
  final clean = (title ?? '').replaceAll(_widthTag, '').trim();
  final value = [
    if (clean.isNotEmpty) clean,
    if (width != null) '[marker-width=$width]',
  ].join(' ');
  return value.isEmpty ? null : value;
}
