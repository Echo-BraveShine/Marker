part of '../../main.dart';

extension _HomeDocumentChecks on _MarkerHomeState {
  CheckDocument _checkDocument(OpenDocument document) => CheckDocument(
    document.id,
    document.name,
    document.id == _workspace.active?.id ? _controller.text : document.text,
    document.path,
  );

  Future<void> _showDocumentChecks({
    OpenDocument? document,
    String? root,
  }) async {
    final unopened = document != null && document.id.startsWith('unopened:')
        ? document.path
        : null;
    if (!mounted) return;
    final id = document?.id ?? _workspace.active?.id;
    CheckRequest request() {
      final documents = ref.read(workspaceProvider).documents;
      return CheckRequest(
        root: root,
        paths: [?unopened],
        buffers: documents.map(_checkDocument).toList(),
        documents: [
          for (final entry in documents)
            if (root == null
                ? entry.id == id
                : entry.path != null &&
                      (p.equals(root, entry.path!) ||
                          p.isWithin(root, entry.path!)))
              _checkDocument(entry),
        ],
      );
    }

    final issue = await showMarkerDialog<CheckIssue>(
      context: context,
      builder: (_) => DocumentCheckPanel(
        request: request,
        workspace: root != null,
        canAuthorize:
            desktopWindow && defaultTargetPlatform == TargetPlatform.macOS,
        onRepair: (issue) async {
          var repaired = false;
          await _action(() async {
            repaired = await _repairCheckIssue(issue);
          });
          return repaired;
        },
      ),
    );
    if (issue == null || !mounted) return;
    await _action(() async {
      if (!await _openCheckIssue(issue)) return;
      if (_mode == 2) _mode = 1;
      _linkedScroll.takeEditorControl();
      _controller.selection = TextSelection(
        baseOffset: issue.start,
        extentOffset: issue.end,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!_isMobile) _focus.requestFocus();
        _focus.context
            ?.findAncestorStateOfType<EditableTextState>()
            ?.bringIntoView(TextPosition(offset: issue.start));
      });
    });
  }

  Future<bool> _openCheckIssue(CheckIssue issue) async {
    final existing = ref
        .read(workspaceProvider)
        .documents
        .where(
          (d) =>
              d.id == issue.document.key ||
              d.path != null &&
                  issue.document.path != null &&
                  p.equals(d.path!, issue.document.path!),
        )
        .firstOrNull;
    if (existing != null) {
      await _selectDocument(existing.id);
    } else if (issue.document.path != null && issue.document.text.isNotEmpty) {
      await _openPath(issue.document.path!);
    } else {
      _toast(_l10n.message(issue.message));
      return false;
    }
    if (_controller.text != issue.document.text ||
        _path != issue.document.path ||
        issue.end > _controller.text.length) {
      _toast(_l10n.message(AppMessage.checkStale));
      return false;
    }
    return true;
  }

  Future<bool> _repairCheckIssue(CheckIssue issue) async {
    if (issue.accessDirectory != null) {
      await _authorizeResourceFolder(issue.accessDirectory!);
      return true;
    }
    if (!await _openCheckIssue(issue)) return false;
    final image = parseResourceReferences(
      _controller.text,
    ).images.where((r) => r.source == issue.value).firstOrNull;
    if (image != null) {
      if (_path != null &&
          (!await DocumentWorkspace.isManaged(_path!) ||
              issue.start < image.start ||
              issue.end > image.end)) {
        final picked = (await _pickResourceImages(multiple: false)).firstOrNull;
        if (picked == null || !mounted) return false;
        final originalPath = folderLocalTarget(issue.value, _path!);
        if (originalPath == null || _controller.text != issue.document.text) {
          return false;
        }
        await _withResourceAccess(
          () => _resources.readImage(
            ResourceInput(name: picked.name, path: picked.path),
          ),
          directory: p.dirname(picked.path),
        );
        return _createDocumentWorkspace(
          _workspace.active!,
          forImport: true,
          relocatedPaths: {originalPath: picked.path},
        );
      }
      final before = _controller.text;
      await _relocateResource(
        issue.value,
        copy: true,
        referenceStart: image.start,
      );
      return _controller.text != before;
    }
    final chosen = await openFile();
    if (chosen == null || !mounted) return false;
    if (_controller.text != issue.document.text) {
      _toast(_l10n.message(AppMessage.checkStale));
      return false;
    }
    await _withResourceAccess(
      () => chosen.length(),
      directory: p.dirname(chosen.path),
    );
    final isDocument = [
      '.md',
      '.markdown',
    ].contains(p.extension(chosen.name).toLowerCase());
    var selectedPath = chosen.path;
    if (!isDocument) {
      final missingPath = folderLocalTarget(issue.value, _path!);
      if (missingPath == null) return false;
      Directory? staging;
      try {
        // Mobile pickers may expose temporary/provider-backed files. Materialize
        // them only for the transaction; the committed copy lives in assets.
        if (_isMobile) {
          staging = await (await getTemporaryDirectory()).createTemp(
            'marker-check-',
          );
          selectedPath = p.join(staging.path, p.basename(chosen.name));
          final sink = File(selectedPath).openWrite();
          var size = 0;
          try {
            await sink.addStream(
              chosen.openRead().map((chunk) {
                size += chunk.length;
                if (size > 64 * 1024 * 1024) {
                  throw const ResourceFailure.localized(
                    AppMessage.folderTooLarge,
                  );
                }
                return chunk;
              }),
            );
          } finally {
            await sink.close();
          }
        }
        return await _createDocumentWorkspace(
          _workspace.active!,
          forImport: true,
          relocatedPaths: {missingPath: selectedPath},
        );
      } finally {
        if (staging != null) await staging.delete(recursive: true);
      }
    }
    if (_isMobile) {
      selectedPath =
          (await ref
                  .read(mobileDocumentStoreProvider)
                  .openImportedDocument(chosen))
              .path;
    }
    final uri = Uri.tryParse(issue.value);
    final reference = resourceReference(selectedPath, _path!);
    final replacement =
        '$reference${uri?.hasQuery == true ? '?${uri!.query}' : ''}${uri?.hasFragment == true ? '#${uri!.fragment}' : ''}';
    if (_controller.text != issue.document.text) {
      _toast(_l10n.message(AppMessage.checkStale));
      return false;
    }
    // Change the selected destination only; preserve labels and other links.
    _controller.value = TextEditingValue(
      text: _controller.text.replaceRange(issue.start, issue.end, replacement),
      selection: TextSelection.collapsed(
        offset: issue.start + replacement.length,
      ),
    );
    _snapshot();
    await _persist();
    return true;
  }
}
