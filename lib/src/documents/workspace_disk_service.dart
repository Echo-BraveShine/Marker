import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../resources/resource_references.dart';
import '../resources/resource_service.dart' show resolveResourceUri;

final workspaceDiskServiceProvider = Provider<WorkspaceDiskService>(
  (ref) => WorkspaceDiskService(),
);

/// Disk inspection and resource rebasing; never changes the live document list.
class WorkspaceDiskService {
  /// Only confirmed missing paths count as deletion; access errors keep tabs open.
  Future<bool> isDeleted(String path) async {
    try {
      await File(path).length();
      return false;
    } on FileSystemException catch (error) {
      return error.osError?.errorCode == 2 || error.osError?.errorCode == 3;
    }
  }

  Future<String> detachImages(String text, String path) async {
    final refs = await parseResourceReferencesAsync(text);
    final replacements = <String, String>{};
    for (final image in refs.images) {
      try {
        final uri = resolveResourceUri(image.source, path);
        if (uri.scheme == 'file') {
          replacements[image.source] = uri.toString();
        }
      } catch (_) {
        /* Keep unsupported references unchanged. */
      }
    }
    return refs.rewrite(text, replacements);
  }
}
