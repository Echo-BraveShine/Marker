part of '../../main.dart';

extension _HomeFolderTransactions on _MarkerHomeState {
  Future<void> _changeWorkspaceFolder(
    String source,
    String action, {
    bool document = false,
  }) async {
    final root = ref.read(folderRootProvider).asData?.value;
    if (root == null) return;
    String? target;
    if (action == 'rename') {
      final name = await _resourceText(
        _l10n.rename,
        _l10n.message(
          document ? AppMessage.documentName : AppMessage.folderName,
        ),
        initial: p.basename(source),
      );
      if (name == null || !mounted) return;
      target = p.join(
        p.dirname(source),
        FolderOperations.validateName(name, document: document),
      );
      if (source == target) return;
    } else if (action == 'move') {
      final destination = await showMarkerDialog<String>(
        context: context,
        builder: (_) => FolderDestinationPanel(root: root, source: source),
      );
      if (destination == null || !mounted) return;
      target = p.join(destination, p.basename(source));
      if (source == target) return;
    }
    _snapshot();
    // Existing disk reconciliation must finish before paths begin changing.
    await _syncDeletedDocuments(duringSave: true);
    if (!mounted) return;
    final canonicalRoot = await Directory(root).resolveSymbolicLinks();
    final openPaths = <String, String>{};
    for (final document in ref.read(workspaceProvider).documents) {
      if (document.path == null) continue;
      String actual;
      try {
        actual = await File(document.path!).resolveSymbolicLinks();
      } on FileSystemException {
        if (p.isWithin(root, document.path!)) rethrow;
        continue;
      }
      if (!p.isWithin(canonicalRoot, actual)) continue;
      if (document.dirty &&
          !await ref
              .read(autosaveProvider.notifier)
              .saveDocument(document.id)) {
        throw ResourceConflict();
      }
      openPaths[document.id] = p.join(
        root,
        p.relative(actual, from: canonicalRoot),
      );
    }
    final plan = await _resourceWork.run(
      _l10n.message(AppMessage.folderWorkspace),
      (token, progress) => FolderTransaction.prepare(
        root: root,
        source: source,
        target: target,
        cancellation: token,
        documentMode: document,
      ),
    );
    if (!mounted) return;
    final confirmed = await showMarkerDialog<bool>(
      context: context,
      builder: (context) => MarkerDialog(
        key: const Key('folder-change-confirmation'),
        title: Text(
          _l10n.message(
            target == null
                ? AppMessage.deleteWorkspaceFolder
                : document
                ? AppMessage.confirmDocumentChange
                : AppMessage.confirmFolderChange,
          ),
        ),
        content: Text(
          target == null
              ? '${_l10n.message(AppMessage.deleteWorkspaceFolderDescription, {'p0': source, 'p1': plan.inventory.length, 'p2': plan.references})}\n\n${_l10n.message(_isMobile ? AppMessage.folderPermanentDelete : AppMessage.folderTrashDelete)}'
              : _l10n.message(
                  document
                      ? AppMessage.documentChangeDescription
                      : AppMessage.folderChangeDescription,
                  {'p0': source, 'p1': target, 'p2': plan.changedDocuments},
                ),
        ),
        actions: [
          MarkerDialogButton(
            primary: target != null,
            isDestructiveAction: target == null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              target == null
                  ? _l10n.message(AppMessage.delete)
                  : _l10n.message(AppMessage.continueText),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _resourceWork.run(_l10n.message(AppMessage.folderWorkspace), (
      token,
      progress,
    ) async {
      if (target == null) {
        await plan.delete(
          (path) =>
              ref.read(resourcePlatformProvider).trash(path, directory: true),
          cancellation: token,
        );
      } else {
        await plan.relocate(_resources, cancellation: token);
      }
      final updates = <String, ({String path, String text})>{};
      final removed = <String>{};
      for (final entry in openPaths.entries) {
        if (target == null && plan.contains(entry.value)) {
          removed.add(entry.key);
        } else if (target != null &&
            (plan.contains(entry.value) ||
                plan.updated.containsKey(entry.value))) {
          updates[entry.key] = (
            path: plan.mapped(entry.value),
            text:
                plan.updated[entry.value] ??
                plan.originals[entry.value] ??
                ref
                    .read(workspaceProvider)
                    .documents
                    .firstWhere((d) => d.id == entry.key)
                    .text,
          );
        }
      }
      final activeId = ref.read(workspaceProvider).activeId;
      final selection = _controller.selection;
      _workspace.applyFolderChange(updates, removed);
      _loadActive();
      if (activeId == ref.read(workspaceProvider).activeId &&
          selection.isValid) {
        _controller.selection = TextSelection(
          baseOffset: selection.baseOffset.clamp(0, _controller.text.length),
          extentOffset: selection.extentOffset.clamp(
            0,
            _controller.text.length,
          ),
        );
      }
      ref
          .read(folderTargetProvider.notifier)
          .select(
            document
                ? p.dirname(target ?? source)
                : target ?? p.dirname(source),
          );
      ref.invalidate(folderEntriesProvider);
      await _persist();
      await updateFolderPreferences(
        plan,
        mobileRoot: await ref.read(mobileDocumentsRootProvider),
      );
      if (mounted) ref.read(folderTreeRevisionProvider.notifier).refresh();
    });
  }
}
