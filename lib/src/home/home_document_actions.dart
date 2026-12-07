part of '../../main.dart';

extension _HomeDocumentActions on _MarkerHomeState {
  Future<void> _selectDocument(String id) async {
    final state = ref.read(workspaceProvider);
    if (state.activeId == id || !state.documents.any((d) => d.id == id)) return;
    _snapshot();
    _workspace.select(id);
    _loadActive();
    unawaited(ref.read(autosaveProvider.notifier).flush());
    await _workspace.persist();
  }

  Future<void> _documentMenu(
    OpenDocument document,
    Offset position, {
    bool unopened = false,
    bool fromFolder = false,
  }) async {
    if (_isMobile) _focus.unfocus();
    final root = ref.read(folderRootProvider).asData?.value;
    final inWorkspace =
        root != null &&
        document.path != null &&
        p.isWithin(root, document.path!);
    final entries = <(String, String, IconData)>[
      if (unopened)
        ('open', _l10n.openDocument, CupertinoIcons.doc_text)
      else ...[
        (
          'save',
          _l10n.message(AppMessage.saveNow),
          CupertinoIcons.square_arrow_down,
        ),
        ('saveAs', _l10n.saveAs, CupertinoIcons.doc_on_doc),
        ('close', _l10n.closeDocument, CupertinoIcons.xmark),
      ],
      (
        'checkDocument',
        _l10n.message(AppMessage.checkDocument),
        CupertinoIcons.checkmark_shield,
      ),
      if (document.path != null)
        (
          'createWorkspace',
          _l10n.message(AppMessage.createDocumentWorkspace),
          CupertinoIcons.folder_badge_plus,
        ),
      if (document.path != null && !fromFolder)
        (
          'workspace',
          _l10n.message(AppMessage.folderWorkspace),
          CupertinoIcons.folder,
        ),
      if (document.path != null)
        ('rename', _l10n.rename, CupertinoIcons.pencil),
      if (document.path != null)
        (
          'delete',
          _isMobile
              ? _l10n.message(AppMessage.deleteDocument)
              : _l10n.moveToTrash,
          CupertinoIcons.trash,
        ),
    ];
    final action = await showMarkerContextMenu(
      context: context,
      position: position,
      entries: entries,
    );
    if (!mounted || action == null) return;
    if (action == 'checkDocument') {
      await _showDocumentChecks(document: document);
      return;
    }
    await _action(() async {
      final current = ref
          .read(workspaceProvider)
          .documents
          .where(
            (d) =>
                d.id == document.id ||
                document.path != null &&
                    d.path != null &&
                    p.equals(d.path!, document.path!),
          )
          .firstOrNull;
      if (action == 'createWorkspace') {
        await _createDocumentWorkspace(current ?? document);
      } else if (action == 'workspace') {
        await _openCurrentDocumentWorkspace(
          documentPath: current?.path ?? document.path,
        );
      } else if (action == 'open') {
        await _openPath(document.path!);
      } else if (inWorkspace && action == 'rename') {
        try {
          await _changeWorkspaceFolder(document.path!, action, document: true);
        } on ResourceConflict {
          throw const ResourceFailure.localized(AppMessage.fileChangedOnDisk);
        }
      } else if (action == 'delete' &&
          current == null &&
          document.path != null) {
        await _deleteWorkspaceFile(document.path!);
      } else if (current != null) {
        if (action == 'save' || action == 'saveAs') {
          await _selectDocument(current.id);
          await _save(as: action == 'saveAs');
        } else if (action == 'rename') {
          await _selectDocument(current.id);
          await _renameResourceDocument();
        } else {
          await _closeDocument(current.id, delete: action == 'delete');
        }
      }
      ref.invalidate(folderEntriesProvider);
    });
  }

  Future<bool> _confirmDeletePath(String path) async =>
      await showMarkerDialog<bool>(
        context: context,
        builder: (context) => MarkerDialog(
          title: Text(
            _isMobile
                ? _l10n.message(AppMessage.deleteDocument2)
                : _l10n.moveToTrashPrompt,
          ),
          content: Text(
            '$path\n\n${_isMobile ? _l10n.message(AppMessage.deleteDocumentConfirmation) : _l10n.moveToTrashContent}',
          ),
          actions: [
            MarkerDialogButton(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                _isMobile
                    ? _l10n.message(AppMessage.delete)
                    : _l10n.moveToTrash,
              ),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _deleteWorkspaceFile(String path) async {
    if (await _confirmDeletePath(path)) {
      await ref.read(resourcePlatformProvider).trash(path);
    }
  }

  Future<bool> _confirmCloseDocument(OpenDocument document) async {
    if (!document.dirty) return true;
    if (document.path != null &&
        await ref.read(autosaveProvider.notifier).saveDocument(document.id)) {
      return true;
    }
    if (!mounted) return false;
    final answer = await showMarkerDialog<int>(
      context: context,
      builder: (context) => MarkerDialog(
        title: Text(_l10n.message(AppMessage.saveChanges)),
        content: Text(
          _l10n.message(AppMessage.valueHasUnsavedChanges, {
            'p0': document.name,
          }),
        ),
        actions: [
          MarkerDialogButton(
            onPressed: () => Navigator.pop(context, 1),
            child: Text(_l10n.message(AppMessage.discard)),
          ),
          MarkerDialogButton(
            primary: true,
            onPressed: () => Navigator.pop(context, 2),
            child: Text(_l10n.message(AppMessage.save)),
          ),
        ],
      ),
    );
    if (answer == 1) return true;
    if (answer != 2 || !mounted) return false;
    final previous = ref.read(workspaceProvider).activeId;
    if (previous != document.id) await _selectDocument(document.id);
    final saved = await _save();
    if (previous != document.id &&
        mounted &&
        ref.read(workspaceProvider).documents.any((d) => d.id == previous)) {
      await _selectDocument(previous!);
    }
    return saved;
  }

  Future<void> _closeDocument(String id, {bool delete = false}) async {
    _snapshot();
    final document = ref
        .read(workspaceProvider)
        .documents
        .where((d) => d.id == id)
        .firstOrNull;
    if (document == null) return;
    if (delete && document.path != null) {
      if (!await _confirmDeletePath(document.path!)) return;
      await ref.read(resourcePlatformProvider).trash(document.path!);
    } else if (!await _confirmCloseDocument(document)) {
      return;
    }
    if (!mounted) return;
    final wasActive = ref.read(workspaceProvider).activeId == id;
    _workspace.remove(id);
    if (wasActive) _loadActive();
    await _persist();
  }

  void _toast(String message) {
    _toastTimer?.cancel();
    _toastEntry?.remove();
    _toastEntry?.dispose();
    final overlay = Overlay.of(context);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: 48,
        left: 32,
        right: 32,
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 560),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: colors.textPrimary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              message,
              style: TextStyle(
                fontFamily: MarkerFonts.ui,
                fontFamilyFallback: MarkerFonts.fallback,
                fontSize: 13,
                color: colors.bgEditor,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    _toastEntry = entry;
    _toastTimer = Timer(const Duration(seconds: 3), () {
      entry.remove();
      entry.dispose();
      _toastEntry = null;
    });
  }

  void _error(Object e) {
    if (mounted) {
      _toast(
        e is ResourceFailure
            ? e.localize(_languageTag)
            : _l10n.message(AppMessage.fileOperationFailedValue, {"p0": e}),
      );
    }
  }

  Future<bool> _confirm() async {
    if (!_dirty) return true;
    await _flushAutosave(force: true);
    if (!mounted) return false;
    if (!_dirty) return true;
    final answer = await showMarkerDialog<int>(
      context: context,
      builder: (context) => MarkerDialog(
        title: Text(_l10n.message(AppMessage.saveChanges)),
        content: Text(
          _l10n.message(AppMessage.valueHasUnsavedChanges, {"p0": _name}),
        ),
        actions: [
          MarkerDialogButton(
            onPressed: () => Navigator.pop(context, 1),
            child: Text(_l10n.message(AppMessage.discard)),
          ),
          MarkerDialogButton(
            primary: true,
            onPressed: () => Navigator.pop(context, 2),
            child: Text(_l10n.message(AppMessage.save)),
          ),
        ],
      ),
    );
    return answer == 1 || (answer == 2 && await _save());
  }
}

extension _HomeWelcomeUpgrade on _MarkerHomeState {
  Future<void> _upgradeWelcomeExamples() async {
    final store = ref.read(sampleDocumentStoreProvider);
    if (store == null) return;
    for (final doc in ref.read(workspaceProvider).documents.toList()) {
      if (doc.path == null ||
          doc.dirty ||
          !SampleDocumentStore.isOlderBundledSample(doc.saved)) {
        continue;
      }
      final upgraded = await store.upgradeIfUnmodified(
        doc.path!,
        defaultMarkdown,
      );
      if (!mounted) return;
      if (upgraded) {
        _workspace.refreshSaved(doc.id, doc.path!, doc.saved, defaultMarkdown);
      }
    }
  }
}
