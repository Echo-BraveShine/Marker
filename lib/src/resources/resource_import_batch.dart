part of '../../main.dart';

extension _ResourceBatchImports on _MarkerHomeState {
  Future<void> _importResourceInputs(List<ResourceInput> inputs) async {
    if (inputs.isEmpty) return;
    final pending = <ResourceInput>[];
    final earlyFailures = <String>[];
    final failedInputs = <ResourceInput>[];
    final initialDocument = _workspace.active?.id;
    if (_path == null || !await DocumentWorkspace.isManaged(_path!)) {
      // Check a readable incoming image before proposing any document move.
      for (var i = 0; i < inputs.length; i++) {
        final input = inputs[i];
        try {
          final bytes = await _withResourceAccess(
            () => _resources.readImage(input),
            directory: input.path == null ? null : p.dirname(input.path!),
          );
          pending.add(ResourceInput(name: input.name, bytes: bytes));
          pending.addAll(inputs.skip(i + 1));
          break;
        } on ResourceCancelled {
          rethrow;
        } catch (error) {
          failedInputs.add(input);
          earlyFailures.add(
            '${input.name}\n${_l10n.message(AppMessage.cannotReadOriginalImage)}\n${_resourceMessage(error)}',
          );
        }
      }
      if (pending.isEmpty) {
        final retry = await _showResourceIssues(earlyFailures, retry: true);
        if (retry && mounted && initialDocument == _workspace.active?.id) {
          await _importResourceInputs(failedInputs);
        }
        return;
      }
    } else {
      pending.addAll(inputs);
    }
    if (!await _ensureResourceDocument(requireWorkspace: true) || !mounted) {
      return;
    }
    final path = _path!, documentId = ref.read(workspaceProvider).activeId;
    final original = _controller.value;
    final markdown = <String>[], failures = <String>[...earlyFailures];
    var cancelled = false;
    var originalBytes = 0, importedBytes = 0;
    await _resourceWork.run(_l10n.message(AppMessage.importingImages), (
      token,
      progress,
    ) async {
      for (var i = 0; i < pending.length; i++) {
        if (token.cancelled) break;
        final input = pending[i];
        var readingSource = true;
        progress(ResourceProgress(i, pending.length, input.name));
        try {
          // Distinguish source-file access from destination-folder access.
          // A dropped file grant does not grant its parent or the MD folder.
          final bytes = await _withResourceAccess(
            () => _resources.readImage(input),
            directory: input.path == null ? null : p.dirname(input.path!),
          );
          {
            readingSource = false;
            await ref.read(workflowPreferencesProvider.notifier).ready;
            final preferences = ref.read(workflowPreferencesProvider);
            final prepared = preferences.compressImports
                ? await _optimizedInput(input, bytes, preferences)
                : ResourceInput(name: input.name, bytes: bytes);
            token.check();
            final image = await _withResourceAccess(
              () => _resources.importImage(path, prepared),
            );
            originalBytes += bytes.length;
            importedBytes += prepared.bytes?.length ?? bytes.length;
            markdown.add(
              imageMarkdown(
                p.basenameWithoutExtension(input.name),
                image.reference,
              ),
            );
          }
        } on ResourceCancelled {
          token.cancelled = true;
          break;
        } catch (e, stack) {
          if (kDebugMode) debugPrint('Image import failed: $e\n$stack');
          failedInputs.add(input);
          failures.add(
            '${input.name}\n${_l10n.message(readingSource ? AppMessage.cannotReadOriginalImage : AppMessage.cannotWriteImageAssets)}\n${_resourceMessage(e)}',
          );
        }
      }
      cancelled = token.cancelled;
      progress(ResourceProgress(markdown.length, pending.length, ''));
      if (markdown.isNotEmpty &&
          mounted &&
          ref.read(workspaceProvider).activeId == documentId) {
        final current = _controller.value;
        final selection = current.text == original.text
            ? original.selection
            : current.selection;
        _insertResourceText(markdown.join('\n'), selection: selection);
      }
    });
    if (markdown.isNotEmpty && mounted) {
      // Persist the Markdown reference before reporting successful photo import.
      await _persist();
      await ref.read(autosaveProvider.notifier).flush(force: true);
    }
    if (failures.isNotEmpty && mounted) {
      final retry = await _showResourceIssues(failures, retry: true);
      if (retry && mounted && _workspace.active?.id == documentId) {
        await _importResourceInputs(failedInputs);
      }
    } else if (cancelled && mounted) {
      _toast(
        _l10n.message(
          markdown.isEmpty
              ? AppMessage.importCancelledOriginalImagesUnchanged
              : AppMessage.importStoppedImagesInserted,
          {'p0': markdown.length},
        ),
      );
    } else if (markdown.isNotEmpty && mounted) {
      _toast(
        _l10n.message(AppMessage.imagesInsertedOriginalsKept, {
              'p0': markdown.length,
            }) +
            (importedBytes < originalBytes
                ? ' · ${(originalBytes / 1024).ceil()} KB → ${(importedBytes / 1024).ceil()} KB'
                : ''),
      );
    }
  }

  void _insertResourceText(
    String text, {
    TextSelection? selection,
    bool smartPaste = false,
  }) {
    final value = _controller.value;
    final active = selection ?? value.selection;
    _controller.value = markdownPasteValue(
      value.copyWith(selection: active),
      text,
      smart: smartPaste && ref.read(workflowPreferencesProvider).smartTyping,
    );
    _focus.requestFocus();
  }
}
