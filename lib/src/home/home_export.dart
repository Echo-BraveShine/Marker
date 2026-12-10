part of '../../main.dart';

extension _HomeExport on _MarkerHomeState {
  Future<void> _exportDocument() async {
    if (_busy || _restoring) return;
    // Capture the unsaved document before either asynchronous dialog opens.
    final snapshot = DocumentExportSnapshot(
      source: _controller.text,
      documentPath: _path,
      title: _name,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    await _action(() async {
      try {
        await ref.read(exportAppearanceProvider.notifier).ready;
        if (!mounted) return;
        var saveToFiles = false;
        String? sourceFormat;
        ref.read(exportSourceFormatProvider.notifier).select(null);
        final options = await showMarkerDialog<DocumentExportOptions>(
          context: context,
          builder: (context) => ExportOptionsPanel(
            zh: _zh,
            mobile: _isMobile,
            onExportSource: _isMobile
                ? (format) => sourceFormat = format
                : null,
            onSaveToFiles:
                _isMobile && defaultTargetPlatform != TargetPlatform.iOS
                ? () {
                    saveToFiles = true;
                  }
                : null,
          ),
        );
        if (!mounted) return;
        if (sourceFormat != null) {
          if (sourceFormat == 'md') {
            await _exportMobileMarkdown();
          } else {
            await _exportMobileDocument();
          }
          return;
        }
        if (options == null) return;
        final workflow = ref.read(documentExportWorkflowProvider);
        final artifact = snapshot.artifact(options, mobile: _isMobile);
        if (_isMobile) {
          await workflow.deliver(
            snapshot: snapshot,
            options: options,
            mobile: true,
            withAccess: <T>(directory, operation) =>
                _withResourceAccess(operation, directory: directory),
            canContinue: () => mounted,
            publish: (bytes, artifact) async {
              if (!saveToFiles) {
                await _shareExportBytes(
                  bytes,
                  artifact.filename,
                  artifact.mime,
                );
                return;
              }
              final saved = await FilePicker.saveFile(
                fileName: artifact.filename,
                bytes: bytes,
                mimeType: artifact.mime,
              );
              if (mounted && saved != null) {
                _toast(_l10n.message(AppMessage.exportComplete));
              }
            },
          );
          return;
        }
        final extension = artifact.extension;
        final target = await _chooseSaveLocation(
          suggestedName: artifact.filename,
          acceptedTypeGroups: [
            XTypeGroup(label: extension.toUpperCase(), extensions: [extension]),
          ],
        );
        if (target == null || !mounted) return;
        final savedPath = await workflow.saveToFile(
          snapshot: snapshot,
          options: options,
          selectedPath: target.path,
          withAccess: <T>(directory, operation) =>
              _withResourceAccess(operation, directory: directory),
          canContinue: () => mounted,
        );
        if (mounted && savedPath != null) {
          _toast(_l10n.message(AppMessage.exportedToValue, {"p0": savedPath}));
        }
      } on ResourceCancelled {
        // Cancelling source-folder authorization leaves the destination intact.
        return;
      } catch (error) {
        if (!mounted) return;
        await showMarkerDialog<void>(
          context: context,
          builder: (_) => MarkerDialog(
            title: Text(_l10n.unableToExport),
            content: Text(
              exportFailureMessage(error, languageTag: _languageTag),
            ),
          ),
        );
      }
    });
  }
}
