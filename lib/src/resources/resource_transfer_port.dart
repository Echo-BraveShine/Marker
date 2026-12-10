import 'dart:io';
import 'resource_models.dart';

/// Operations remain virtual on the facade so custom readers/writers and rollback overrides apply.
abstract interface class ResourceImportPort {
  Future<ResourceInput> download(
    String source,
    ResourceCancellation cancellation,
  );
  Future<ManagedImage> importImage(String documentPath, ResourceInput input);
  Future<void> rollbackImports(
    String documentPath,
    Iterable<ManagedImage> images,
  );
}

abstract interface class ResourceArchivePort {
  Future<ResourceResult> saveCopy({
    required String text,
    required String sourcePath,
    required String targetPath,
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  });
}

abstract interface class ResourceCopyPort
    implements ResourceImportPort, ResourceArchivePort {
  Future<ResourceInventory> scan(String text, String? documentPath);
  Future<Directory> resourceDirectory(String documentPath);
  Future<void> atomicWrite(File target, String text);
  Future<void> updateExistingDocument(
    File target,
    String text,
    String expected,
  );
  Future<ResourceResult> collect({
    required String text,
    required String documentPath,
    bool downloadRemote = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  });
}
