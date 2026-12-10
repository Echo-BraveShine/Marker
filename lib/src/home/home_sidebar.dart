part of '../../main.dart';

extension _HomeSidebar on _MarkerHomeState {
  Widget _buildSidebar() => WorkbenchSidebar(
    mobile: _isMobile,
    onToggle: () {
      _sidebar = !_sidebar;
      _revealSelectedDocument();
    },
    onSettings: _settings,
    onSectionSelected: (section) {
      if (section == SidebarSection.files) _revealSelectedDocument();
      if (section == SidebarSection.outline) _trackOutline(_outlineFromPreview);
    },
    files: SidebarFilesPanel(
      mobile: _isMobile,
      documentsScroll: _documentsScroll,
      onSelect: _selectDocument,
      onActivate: (id) => _action(() => _selectDocument(id)),
      onDocumentMenu: _documentMenu,
      onError: _error,
      onQuickOpen: _quickOpenDocument,
      onBack: _showDocumentList,
      onOpenEntry: (path) => _action(() => _openWorkspaceEntry(path)),
      onManageEntry: _folderEntryMenu,
    ),
    resources: SidebarResourcesPane(
      mobile: _isMobile,
      editor: _controller,
      onImport: _importPictures,
      onMenu: _resourceMenu,
      onItem: _resourceItemMenu,
      onItemAt: (item, position) => _resourceItemMenu(item, position: position),
      onMenuAt: (position) => _resourceMenu(position: position),
      onLocate: _locateResourceInEditor,
      onPreview: _previewResourceImage,
    ),
    outline: SidebarOutlinePane(
      mobile: _isMobile,
      editor: _controller,
      onSelect: _selectHeading,
    ),
  );
}
