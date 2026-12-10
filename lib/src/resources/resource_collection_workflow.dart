import 'dart:io';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_models.dart';
import 'resource_paths.dart';
import 'resource_references.dart';
import 'resource_transfer_port.dart';

class ResourceCollectionWorkflow {
  const ResourceCollectionWorkflow(this.operations);
  final ResourceImportPort operations;
  Future<ResourceResult> collect({
    required String text,
    required String documentPath,
    bool downloadRemote = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) async {
    final token = cancellation ?? ResourceCancellation();
    final refs = await parseResourceReferencesAsync(text);
    final sources = refs.images.map((r) => r.source).toSet().toList();
    final replacements = <String, String>{},
        images = <ManagedImage>[],
        issues = <ResourceIssue>[];
    issues.addAll(
      refs.unsupported.map(
        (s) => ResourceIssue.localized(s, AppMessage.unsupportedSyntaxKept),
      ),
    );
    for (var i = 0; i < sources.length; i++) {
      if (token.cancelled) {
        await operations.rollbackImports(documentPath, images);
        token.check();
      }
      final source = sources[i];
      onProgress?.call(ResourceProgress(i, sources.length, source));
      if (token.cancelled) {
        await operations.rollbackImports(documentPath, images);
        token.check();
      }
      try {
        final uri = resolveResourceUri(source, documentPath);
        ResourceInput input;
        if (['http', 'https'].contains(uri.scheme)) {
          if (!downloadRemote) continue;
          input = await operations.download(source, token);
        } else if (uri.scheme == 'file') {
          final file = File.fromUri(uri);
          if (!await file.exists()) {
            throw const ResourceFailure.localized(AppMessage.imageNotFound);
          }
          input = ResourceInput(name: p.basename(file.path), path: file.path);
        } else {
          throw const ResourceFailure.localized(
            AppMessage.unsupportedImageAddress,
          );
        }
        final image = await operations.importImage(documentPath, input);
        images.add(image);
        replacements[source] = image.reference;
      } on ResourceCancelled {
        await operations.rollbackImports(documentPath, images);
        rethrow;
      } catch (e) {
        issues.add(
          e is ResourceFailure
              ? e.toIssue(source)
              : ResourceIssue.localized(
                  source,
                  AppMessage.cannotReadOrCopyImage,
                ),
        );
      }
    }
    if (token.cancelled) {
      await operations.rollbackImports(documentPath, images);
      token.check();
    }
    onProgress?.call(ResourceProgress(sources.length, sources.length, ''));
    return ResourceResult(refs.rewrite(text, replacements), images, issues);
  }
}
