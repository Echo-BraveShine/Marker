part of '../../main.dart';

extension _HomeWorkspaceCreation on _MarkerHomeState {
  Future<bool> _ensureDocumentWorkspace() async {
    if (_path == null) return false;
    if (await DocumentWorkspace.isManaged(_path!)) return true;
    final document = _workspace.active;
    return document != null &&
        await _createDocumentWorkspace(document, forImport: true);
  }

  Future<bool> _createDocumentWorkspace(
    OpenDocument document, {
    bool forImport = false,
    Map<String, String> relocatedPaths = const {},
  }) async {
    _snapshot();
    final current =
        ref
            .read(workspaceProvider)
            .documents
            .where((d) => d.id == document.id)
            .firstOrNull ??
        document;
    if (current.path == null) return false;
    if (current.dirty &&
        !await ref.read(autosaveProvider.notifier).saveDocument(current.id)) {
      throw const ResourceFailure.localized(AppMessage.fileChangedOnDisk);
    }
    await _syncDeletedDocuments(duringSave: true);
    if (!mounted) return false;
    final relocated = <String, String>{...relocatedPaths};
    while (mounted) {
      final plan = await _resourceWork.run(
        _l10n.message(AppMessage.createDocumentWorkspace),
        (token, progress) => _withResourceAccess(
          () => WorkspacePlan.prepare(
            current.path!,
            relocated: relocated,
            cancellation: token,
          ),
          directory: p.dirname(current.path!),
        ),
      );
      if (!mounted) return false;
      final choice = await showMarkerDialog<WorkspaceReviewChoice>(
        context: context,
        builder: (_) => WorkspaceReviewPanel(
          plan: plan,
          forImport: forImport,
          canAuthorize:
              desktopWindow && defaultTargetPlatform == TargetPlatform.macOS,
        ),
      );
      if (choice == null || !mounted) return false;
      if (choice.action == 'retry') continue;
      if (choice.action == 'locate') {
        final file = await openFile();
        if (file != null) relocated[choice.issue!.path] = file.path;
        continue;
      }
      if (choice.action == 'authorize') {
        await _authorizeResourceFolder(
          p.dirname(relocated[choice.issue!.path] ?? choice.issue!.path),
        );
        continue;
      }
      if (choice.action != 'create' || plan.issues.isNotEmpty) return false;
      final selection = _controller.selection;
      final activeId = _workspace.active?.id;
      try {
        await _resourceWork.run(
          _l10n.message(AppMessage.createDocumentWorkspace),
          (token, progress) => _withResourceAccess(
            () => plan.commit(_resources, cancellation: token),
            directory: p.dirname(plan.source),
          ),
        );
      } on ResourceConflict {
        throw const ResourceFailure.localized(AppMessage.fileChangedOnDisk);
      }
      _workspace.applyFolderChange({
        current.id: (path: plan.target, text: plan.text),
      }, {});
      if (activeId == current.id) {
        _loadActive();
        if (selection.isValid) {
          _controller.selection = TextSelection(
            baseOffset: plan.mapOffset(selection.baseOffset),
            extentOffset: plan.mapOffset(selection.extentOffset),
          );
        }
      }
      final mobileRoot = await ref.read(mobileDocumentsRootProvider);
      await _updateWorkspaceImportIndex(plan, mobileRoot);
      await ref
          .read(folderRootProvider.notifier)
          .open(
            plan.directory,
            internal:
                mobileRoot != null &&
                (p.equals(mobileRoot, plan.directory) ||
                    p.isWithin(mobileRoot, plan.directory)),
          );
      ref.invalidate(folderEntriesProvider);
      ref.read(folderTreeRevisionProvider.notifier).refresh();
      _resourceWork.refresh();
      await _persist();
      if (!forImport) {
        ref.read(sidebarSectionProvider.notifier).select(SidebarSection.files);
        ref.read(folderTreeVisibleProvider.notifier).show();
        _sidebar = true;
      }
      return true;
    }
    return false;
  }
}

Future<void> _updateWorkspaceImportIndex(
  WorkspacePlan plan,
  String? root,
) async {
  if (root == null) return;
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString('mobileImportsV1');
  if (raw == null) return;
  try {
    final index = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    var changed = false;
    for (final key in index.keys.toList()) {
      final value = index[key];
      if (value is String &&
          p.equals(p.normalize(p.join(root, value)), plan.source)) {
        index[key] = p.relative(plan.target, from: root);
        changed = true;
      }
    }
    if (changed) await prefs.setString('mobileImportsV1', jsonEncode(index));
  } on FormatException {
    /* Preserve unknown import indices. */
  } on TypeError {
    /* Preserve unknown import indices. */
  }
}
