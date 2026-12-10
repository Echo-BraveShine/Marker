import 'dart:io';
import 'dart:typed_data';
import 'resource_transfer_port.dart';
import 'resource_collection_workflow.dart';
import 'resource_copy_workflow.dart';
import 'resource_archive_workflow.dart';
import 'resource_models.dart';
import 'resource_atomic_writer.dart';
import 'resource_image_reader.dart';
import 'resource_downloader.dart';
import 'resource_directory_resolver.dart';
import 'resource_image_importer.dart';
import 'resource_inventory_service.dart';
import 'resource_rename_workflow.dart';
export 'resource_models.dart';
export 'resource_paths.dart';

const resourceImageExtensions = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'];

/// Public entry points stay on the class so subclass overrides keep working.
/// Reading, downloading and atomic publication delegate to independent services;
/// collection, copy and archive workflows use explicit operation interfaces.
class DocumentResourceService implements ResourceCopyPort {
  DocumentResourceService({this.validateImage});

  final Future<void> Function(Uint8List)? validateImage;

  final _writer = ResourceAtomicWriter();
  final _downloader = ResourceDownloader();
  final _directories = ResourceDirectoryResolver();
  ResourceImageImporter get _images => ResourceImageImporter(
    readImage: readImage,
    resourceDirectory: resourceDirectory,
    atomicWrite: atomicWrite,
  );
  ResourceInventoryService get _inventory =>
      ResourceInventoryService(atomicWrite: atomicWrite, findUnused: unused);

  static const maxImageBytes = resourceMaxImageBytes;

  @override
  Future<Directory> resourceDirectory(String documentPath) =>
      _directories.resolve(documentPath);

  Future<Uint8List> readImage(ResourceInput input) =>
      ResourceImageReader(validateImage: validateImage).read(input);

  @override
  Future<ManagedImage> importImage(String documentPath, ResourceInput input) =>
      _images.importImage(documentPath, input);

  @override
  Future<void> updateExistingDocument(
    File target,
    String text,
    String expected,
  ) => _writer.withExpectation(
    target,
    expected,
    () => atomicWrite(target, text),
  );

  @override
  Future<void> atomicWrite(File target, String text) =>
      _writer.atomicWrite(target, text);

  @override
  Future<ResourceInventory> scan(String text, String? documentPath) =>
      _inventory.scan(text, documentPath);

  @override
  Future<ResourceInput> download(
    String source,
    ResourceCancellation cancellation,
  ) => _downloader.download(source, cancellation);

  @override
  Future<ResourceResult> collect({
    required String text,
    required String documentPath,
    bool downloadRemote = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) => ResourceCollectionWorkflow(this).collect(
    text: text,
    documentPath: documentPath,
    downloadRemote: downloadRemote,
    cancellation: cancellation,
    onProgress: onProgress,
  );

  @override
  Future<void> rollbackImports(
    String documentPath,
    Iterable<ManagedImage> images,
  ) => _images.rollbackImports(documentPath, images);

  Future<String> renameDocument({
    required String sourcePath,
    required String targetPath,
    required String text,
  }) => ResourceRenameWorkflow(
    atomicWrite,
  ).renameDocument(sourcePath: sourcePath, targetPath: targetPath, text: text);

  /// Stages a standalone copy. The destination document is published last.
  @override
  Future<ResourceResult> saveCopy({
    required String text,
    required String sourcePath,
    required String targetPath,
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) => ResourceCopyWorkflow(this).saveCopy(
    text: text,
    sourcePath: sourcePath,
    targetPath: targetPath,
    downloadRemote: downloadRemote,
    allowIncomplete: allowIncomplete,
    cancellation: cancellation,
    onProgress: onProgress,
  );

  Future<List<UnusedResource>> unused(
    String documentPath,
    Iterable<ResourceDraft> drafts,
  ) => _inventory.unused(documentPath, drafts);

  Future<int> trashUnused(
    String documentPath,
    List<UnusedResource> selected,
    Iterable<ResourceDraft> drafts,
    Future<void> Function(String) trash,
  ) => _inventory.trashUnused(documentPath, selected, drafts, trash);

  Future<List<ResourceIssue>> package({
    required String text,
    required String sourcePath,
    required String zipPath,
    bool downloadRemote = false,
    bool allowIncomplete = false,
    ResourceCancellation? cancellation,
    void Function(ResourceProgress)? onProgress,
  }) =>
      ResourceArchiveWorkflow(
        operations: this,
        resourceDirectory: resourceDirectory,
        atomicWrite: atomicWrite,
      ).package(
        text: text,
        sourcePath: sourcePath,
        zipPath: zipPath,
        downloadRemote: downloadRemote,
        allowIncomplete: allowIncomplete,
        cancellation: cancellation,
        onProgress: onProgress,
      );
}
