import 'dart:io';
import 'package:path/path.dart' as p;

Uri resolveResourceUri(
  String source,
  String? documentPath, {
  bool preserveDecorations = false,
}) {
  var decoded = source;
  try {
    decoded = Uri.decodeFull(source);
  } catch (_) {}
  if (RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(decoded) ||
      decoded.startsWith(r'\\')) {
    return Uri.file(decoded, windows: true);
  }
  var uri = Uri.parse(source);
  if (!uri.hasScheme && documentPath != null) {
    uri = File(documentPath).absolute.uri.resolveUri(uri);
  }
  if (uri.scheme == 'file' && !preserveDecorations) {
    uri = Uri(scheme: 'file', host: uri.host, path: uri.path);
  }
  return uri;
}

String resourceReference(String filePath, String documentPath) {
  final relative = p.relative(filePath, from: p.dirname(documentPath));
  if (p.isAbsolute(relative)) return File(filePath).uri.toString();
  return Uri(pathSegments: p.split(relative)).toString();
}

String imageMarkdown(String alt, String source) =>
    '![${alt.replaceAll(r'\', r'\\').replaceAll('[', r'\[').replaceAll(']', r'\]')}](<$source>)';
