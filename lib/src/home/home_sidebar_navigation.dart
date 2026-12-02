part of '../../main.dart';

extension _HomeSidebarNavigation on _MarkerHomeState {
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

  Widget _sidebarSectionButton(
    SidebarSection section,
    IconData icon,
    String label,
    MarkerColors c,
  ) {
    final selected = ref.watch(sidebarSectionProvider) == section;
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: label,
        child: SizedBox(
          width: 34,
          height: 44,
          child: CupertinoButton(
            key: ValueKey('sidebar-section-${section.name}'),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
            minimumSize: Size.zero,
            onPressed: _busy || _restoring
                ? null
                : () {
                    ref.read(sidebarSectionProvider.notifier).select(section);
                    if (section == SidebarSection.files) {
                      _revealSelectedDocument();
                    }
                    if (section == SidebarSection.outline) {
                      _trackOutline(_outlineFromPreview);
                    }
                  },
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? c.bgSelected : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                size: 16,
                color: selected ? c.textAccent : c.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilesPanel({
    required MarkerColors c,
    required bool expanded,
    required Widget documents,
  }) {
    if (!expanded) return documents;
    final root = ref.watch(folderRootProvider).asData?.value;
    final tree = root != null && ref.watch(folderTreeVisibleProvider);
    return Column(
      key: const Key('sidebar-files-panel'),
      children: [
        Expanded(
          child: tree
              ? FolderSidebar(
                  onBack: () {
                    if (!_busy) _showDocumentList();
                  },
                  onManage: _folderEntryMenu,
                  onOpen: (path) => _action(() => _openWorkspaceEntry(path)),
                  activePath: _path,
                  mobile: _isMobile,
                )
              : documents,
        ),
      ],
    );
  }
}
