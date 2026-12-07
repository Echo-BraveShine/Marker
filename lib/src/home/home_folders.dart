part of '../../main.dart';

extension _HomeFolders on _MarkerHomeState {
  Future<void> _folderEntryMenu(
    String path,
    bool directory,
    Offset position,
  ) async {
    if (_busy || _restoring) return;
    final root = ref.read(folderRootProvider).asData?.value;
    if (root == null) return;
    if (!directory && isWorkspaceImage(path)) {
      await _workspaceImageMenu(path, position: position);
      return;
    }
    if (!directory) {
      final document = ref
          .read(workspaceProvider)
          .documents
          .where((d) => d.path != null && p.equals(d.path!, path))
          .firstOrNull;
      await _documentMenu(
        document ??
            OpenDocument(id: 'unopened:$path', path: path, text: '', saved: ''),
        position,
        unopened: document == null,
        fromFolder: true,
      );
      if (mounted) ref.invalidate(folderEntriesProvider);
      return;
    }
    final action = await showMarkerContextMenu(
      context: context,
      position: position,
      entries: [
        if (!_isMobile)
          (
            'openDirectory',
            _l10n.message(AppMessage.openFolderWorkspace),
            CupertinoIcons.folder_open,
          ),
        ('document', _l10n.newDocument, CupertinoIcons.doc_append),
        (
          'checkWorkspace',
          _l10n.message(AppMessage.checkWorkspace),
          CupertinoIcons.checkmark_shield,
        ),
        (
          'refresh',
          _l10n.message(AppMessage.refreshWorkspace),
          CupertinoIcons.arrow_clockwise,
        ),
        if (p.equals(root, path)) ...[
          (
            'close',
            _l10n.message(AppMessage.closeWorkspace),
            CupertinoIcons.xmark,
          ),
        ],
      ],
    );
    if (action == null || !mounted) return;
    if (action == 'checkWorkspace') {
      await _showDocumentChecks(root: path);
    } else if (action == 'refresh') {
      ref.invalidate(folderEntriesProvider);
    } else if (action == 'close') {
      await ref.read(folderRootProvider.notifier).close();
    } else if (action == 'openDirectory') {
      await _action(
        () => ref.read(resourcePlatformProvider).openDirectory(path),
      );
    } else if (action == 'document') {
      await _action(
        () =>
            _createNewDocument(path, name: 'Untitled.md', fixedDirectory: true),
      );
    }
  }

  Future<void> _openCurrentDocumentWorkspace({String? documentPath}) async {
    final path = documentPath ?? _workspace.active?.path ?? _path;
    final root = ref.read(folderRootProvider).asData?.value;
    if (path == null) {
      if (root == null) {
        _toast(_l10n.message(AppMessage.saveTheDocumentFirst));
      } else {
        ref.read(folderTreeVisibleProvider.notifier).show();
      }
      return;
    }
    final mobileRoot = await ref.read(mobileDocumentsRootProvider);
    if (!mounted) return;
    final directory = p.dirname(path);
    try {
      await ref
          .read(folderRootProvider.notifier)
          .open(
            directory,
            internal:
                mobileRoot != null &&
                (p.equals(directory, mobileRoot) ||
                    p.isWithin(mobileRoot, directory)),
          );
    } on FileSystemException {
      if (!desktopWindow || defaultTargetPlatform != TargetPlatform.macOS) {
        rethrow;
      }
      final granted = await ref
          .read(resourcePlatformProvider)
          .authorizeDirectory(
            directory,
            languageTag: _languageTag,
            forWorkspace: true,
          );
      if (granted == null || !mounted) return;
      if (!p.equals(granted, directory) && !p.isWithin(granted, directory)) {
        throw const ResourceFailure.localized(
          AppMessage.chooseTheContainingFolderOrOneOfItsParentFolders,
        );
      }
      // A grant may cover a parent folder; keep the requested workspace root.
      await ref.read(folderRootProvider.notifier).open(directory);
    }
    if (!mounted) return;
    ref.read(folderTargetProvider.notifier).select(p.dirname(path));
    ref.invalidate(folderEntriesProvider);
    ref.read(folderTreeRevisionProvider.notifier).refresh();
    ref.read(folderTreeVisibleProvider.notifier).show();
    ref.read(sidebarSectionProvider.notifier).select(SidebarSection.files);
    _sidebar = true;
  }
}
