import '../l10n/message_catalog.dart';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'document_exporter.dart';
import 'export_destination.dart';

typedef DocumentRender =
    Future<Uint8List> Function({
      required String source,
      required String title,
      String? documentPath,
      required DocumentExportOptions options,
      required bool dark,
    });
typedef DirectoryAccess =
    Future<T> Function<T>(String directory, Future<T> Function() operation);

final documentExportWorkflowProvider = Provider(
  (ref) => DocumentExportWorkflow(
    renderDocument: ref.watch(exportControllerProvider.notifier).export,
  ),
);

/// Freeze the source before opening asynchronous export/destination panels.
class DocumentExportSnapshot {
  const DocumentExportSnapshot({
    required this.source,
    required this.title,
    required this.documentPath,
    required this.dark,
  });
  final String source, title;
  final String? documentPath;
  final bool dark;

  ExportArtifact artifact(
    DocumentExportOptions options, {
    bool mobile = false,
  }) {
    final basename = title.replaceFirst(
      RegExp(r'\.(md|markdown)$', caseSensitive: false),
      '',
    );
    final split =
        mobile &&
        options.format == DocumentExportFormat.png &&
        options.splitPng;
    return ExportArtifact(
      filename: split
          ? '$basename-images.zip'
          : '$basename.${options.format.name}',
      extension: split ? 'zip' : options.format.name,
      mime: split
          ? 'application/zip'
          : switch (options.format) {
              DocumentExportFormat.pdf => 'application/pdf',
              DocumentExportFormat.png => 'image/png',
              DocumentExportFormat.html => 'text/html',
            },
    );
  }
}

class ExportArtifact {
  const ExportArtifact({
    required this.filename,
    required this.extension,
    required this.mime,
  });
  final String filename, extension, mime;
}

/// Rendering and publication order are testable without a widget or navigator.
/// The caller supplies platform folder authorization and owns sharing/pickers.
class DocumentExportWorkflow {
  DocumentExportWorkflow({
    required this.renderDocument,
    ExportDestinationWriter? writer,
  }) : _writer = writer ?? ExportDestinationWriter();
  final DocumentRender renderDocument;
  final ExportDestinationWriter _writer;

  Future<Uint8List> render(
    DocumentExportSnapshot snapshot,
    DocumentExportOptions options,
  ) => renderDocument(
    source: snapshot.source,
    title: snapshot.title,
    documentPath: snapshot.documentPath,
    options: options,
    dark: snapshot.dark,
  );

  /// Shared by five-platform file export, native sharing and mobile file pickers.
  /// Authorization covers rendering local resources; stale views cannot publish.
  Future<Uint8List?> _prepare({
    required DocumentExportSnapshot snapshot,
    required DocumentExportOptions options,
    required DirectoryAccess withAccess,
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return null;
    Future<Uint8List?> renderIfCurrent() async =>
        canContinue() ? render(snapshot, options) : null;
    final source = snapshot.documentPath;
    final bytes = source == null
        ? await renderIfCurrent()
        : await withAccess(p.dirname(source), renderIfCurrent);
    if (bytes == null || !canContinue()) return null;
    if (bytes.isEmpty) {
      throw const ExportDestinationException.localized(
        AppMessage.exportDataCannotBeEmpty,
      );
    }
    return bytes;
  }

  Future<bool> deliver({
    required DocumentExportSnapshot snapshot,
    required DocumentExportOptions options,
    required bool mobile,
    required DirectoryAccess withAccess,
    required bool Function() canContinue,
    required Future<void> Function(Uint8List bytes, ExportArtifact artifact)
    publish,
  }) async {
    final bytes = await _prepare(
      snapshot: snapshot,
      options: options,
      withAccess: withAccess,
      canContinue: canContinue,
    );
    if (bytes == null || !canContinue()) return false;
    await publish(bytes, snapshot.artifact(options, mobile: mobile));
    return true;
  }

  Future<String?> saveToFile({
    required DocumentExportSnapshot snapshot,
    required DocumentExportOptions options,
    required String selectedPath,
    required DirectoryAccess withAccess,
    required bool Function() canContinue,
  }) async {
    final extension = snapshot.artifact(options).extension;
    // Validate before rendering, then revalidate again in the destination writer.
    final target = _writer.resolvePath(
      selectedPath,
      extension: extension,
      sourcePath: snapshot.documentPath,
    );
    final source = snapshot.documentPath;
    final bytes = await _prepare(
      snapshot: snapshot,
      options: options,
      withAccess: withAccess,
      canContinue: canContinue,
    );
    if (bytes == null) return null;
    return withAccess(
      p.dirname(target),
      () async => canContinue()
          ? _writer.write(
              bytes,
              selectedPath: selectedPath,
              extension: extension,
              sourcePath: source,
            )
          : null,
    );
  }
}
