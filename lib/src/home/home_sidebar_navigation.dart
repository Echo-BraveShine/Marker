part of '../../main.dart';

extension _HomeSidebarNavigation on _MarkerHomeState {
  Future<void> _quickOpenDocument() async {
    if (_busy || _restoring) return;
    _focus.unfocus();
    final result = await showMarkerDialog<QuickOpenEntry>(
      context: context,
      builder: (_) => QuickOpenPanel(
        root: ref.read(folderRootProvider).asData?.value,
        documents: [
          for (final doc in ref.read(workspaceProvider).documents)
            (name: doc.name, path: doc.path, id: doc.id),
        ],
      ),
    );
    if (!mounted || result == null) return;
    await _action(() async {
      if (result.id != null &&
          ref.read(workspaceProvider).documents.any((d) => d.id == result.id)) {
        await _selectDocument(result.id!);
      } else if (result.path != null) {
        await _openWorkspaceEntry(result.path!);
      }
    });
    if (mounted && _mode != 2) _focus.requestFocus();
  }

  void _showDocumentList() {
    ref.read(folderTreeVisibleProvider.notifier).hide();
    _revealSelectedDocument();
  }

  void _revealSelectedDocument() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_documentsScroll.hasClients) return;
      final workspace = ref.read(workspaceProvider);
      final index = workspace.documents.indexWhere(
        (d) => d.id == workspace.activeId,
      );
      if (index < 0) return;
      final extent = _isMobile ? 48.0 : 36.0;
      final top = index * extent;
      final position = _documentsScroll.position;
      final bottom = top + extent;
      if (top < position.pixels ||
          bottom > position.pixels + position.viewportDimension) {
        _documentsScroll.jumpTo(
          (top < position.pixels ? top : bottom - position.viewportDimension)
              .clamp(0.0, position.maxScrollExtent),
        );
      }
    });
  }
}
