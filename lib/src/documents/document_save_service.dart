import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../resources/resource_provider.dart';
import '../resources/resource_references.dart';
import '../resources/resource_service.dart';

final documentSaveServiceProvider = Provider(
  (ref) => DocumentSaveService(ref.watch(resourceServiceProvider)),
);

/// A captured request, independent of the currently selected editor tab.
class DocumentSavePlan {
  const DocumentSavePlan({
    required this.text,
    required this.sourcePath,
    required this.targetPath,
    required this.inventory,
  });
  final String text, targetPath;
  final String? sourcePath;
  final ResourceInventory? inventory;
  bool get copying => sourcePath != null && !p.equals(sourcePath!, targetPath);
  bool get needsCollection => inventory != null;
}

/// Plans resource handling and executes disk writes. Dialogs, permission prompts
/// and applying the resulting text to the editor belong to the caller.
class DocumentSaveService {
  DocumentSaveService(this._resources);
  final DocumentResourceService _resources;

  Future<DocumentSavePlan> prepare({
    required String text,
    required String? sourcePath,
    required String targetPath,
  }) async {
    ResourceInventory? inventory;
    if (sourcePath == null || !p.equals(sourcePath, targetPath)) {
      final references = await parseResourceReferencesAsync(text);
      if (references.images.isNotEmpty || references.unsupported.isNotEmpty) {
        inventory = await _resources.scan(text, sourcePath ?? targetPath);
      }
    }
    return DocumentSavePlan(
      text: text,
      sourcePath: sourcePath,
      targetPath: targetPath,
      inventory: inventory,
    );
  }

  Future<ResourceResult> commit(
    DocumentSavePlan plan, {
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) async {
    if (plan.needsCollection) {
      return _resources.saveCopy(
        text: plan.text,
        sourcePath: plan.sourcePath ?? plan.targetPath,
        targetPath: plan.targetPath,
        downloadRemote: downloadRemote,
        allowIncomplete: allowIncomplete,
        cancellation: cancellation,
        onProgress: onProgress,
      );
    }
    cancellation?.check();
    await _resources.atomicWrite(File(plan.targetPath), plan.text);
    return ResourceResult(plan.text, const [], const []);
  }
}
