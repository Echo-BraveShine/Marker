part of '../../main.dart';

extension _HomeSidebar on _MarkerHomeState {
  Widget _buildSidebar({
    required MarkerColors c,
    required WorkspaceState workspace,
  }) => Container(
    key: const Key('document-sidebar'),
    width:
        (_sidebar
            ? (_isMobile ? 160.0 : ref.watch(themeProvider).sidebarWidth)
            : (_isMobile ? 48.0 : 56.0)) +
        (_isMobile ? MobileCutoutArea.controlsOf(context).left : 0),
    clipBehavior: Clip.hardEdge,
    decoration: BoxDecoration(color: c.bgSidebar),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final expanded = _sidebar;
        return Column(
          children: [
            Container(
              height: MarkerStyle.toolbarHeight,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.separatorSoft)),
              ),
              padding: EdgeInsets.only(
                left: _isMobile ? MobileCutoutArea.controlsOf(context).left : 0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: _l10n.toggleSidebar,
                      child: CupertinoButton(
                        key: const Key('sidebar-files-toggle'),
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        onPressed: _busy || _restoring
                            ? null
                            : () {
                                _update(() => _sidebar = !_sidebar);
                                _revealSelectedDocument();
                              },
                        child: SizedBox(
                          height: 44,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: Icon(
                                  CupertinoIcons.sidebar_left,
                                  size: 16,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (expanded) ...[
                    _sidebarSectionButton(
                      SidebarSection.resources,
                      CupertinoIcons.photo_on_rectangle,
                      _l10n.documentResources,
                      c,
                    ),
                    _sidebarSectionButton(
                      SidebarSection.files,
                      CupertinoIcons.folder,
                      _l10n.files,
                      c,
                    ),
                    _sidebarSectionButton(
                      SidebarSection.outline,
                      CupertinoIcons.list_bullet,
                      _l10n.message(AppMessage.documentOutline),
                      c,
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: _isMobile ? MobileCutoutArea.insetsOf(context).left : 0,
                ),
                child:
                    ref.watch(sidebarSectionProvider) ==
                            SidebarSection.outline &&
                        expanded
                    ? Consumer(
                        builder: (context, outlineRef, _) => OutlineSidebar(
                          headings: outlineRef.watch(documentOutlineProvider),
                          offset:
                              outlineRef.watch(outlineViewportOffsetProvider) ??
                              (_controller.selection.isValid
                                  ? _controller.selection.extentOffset
                                  : 0),
                          colors: c,
                          mobile: _isMobile,
                          onSelect: _selectHeading,
                        ),
                      )
                    : ref.watch(sidebarSectionProvider) ==
                              SidebarSection.resources &&
                          expanded
                    ? ResourceSidebar(
                        mobile: _isMobile,
                        text: _controller.text,
                        path: _path,
                        zh: _zh,
                        onImport: () => _importPictures(),
                        onMenu: _resourceMenu,
                        onItem: _resourceItemMenu,
                        onItemAt: (item, position) =>
                            _resourceItemMenu(item, position: position),
                        onMenuAt: (position) =>
                            _resourceMenu(position: position),
                        scrollId: workspace.activeId,
                        onLocate: _locateResourceInEditor,
                        onPreview: _previewResourceImage,
                      )
                    : _buildFilesPanel(
                        c: c,
                        expanded: expanded,
                        documents: ListView.builder(
                          key: const PageStorageKey('opened-documents-scroll'),
                          controller: _documentsScroll,
                          itemExtent: _isMobile ? 48 : 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          itemCount: workspace.documents.length,
                          itemBuilder: (context, index) {
                            final document = workspace.documents[index];
                            return GestureDetector(
                              onLongPressStart:
                                  _isMobile && !_busy && !_restoring
                                  ? (details) => _documentMenu(
                                      document,
                                      details.globalPosition,
                                    )
                                  : null,
                              onSecondaryTapUp: _busy || _restoring
                                  ? null
                                  : (details) => _documentMenu(
                                      document,
                                      details.globalPosition,
                                    ),
                              child: Semantics(
                                selected: document.id == workspace.activeId,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: MarkerHoverSurface(
                                    onTap: _busy || _restoring
                                        ? null
                                        : () => _action(
                                            () => _selectDocument(document.id),
                                          ),
                                    child: Container(
                                      height: _isMobile ? 44 : 32,
                                      decoration: BoxDecoration(
                                        color: document.id == workspace.activeId
                                            ? c.bgSelected
                                            : null,
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Padding(
                                            padding: EdgeInsets.only(
                                              right: expanded
                                                  ? (_isMobile ? 44 : 32)
                                                  : 0,
                                            ),
                                            child: Tooltip(
                                              triggerMode: _isMobile
                                                  ? TooltipTriggerMode.manual
                                                  : TooltipTriggerMode
                                                        .longPress,
                                              message:
                                                  document.path ??
                                                  document.name,
                                              child: CupertinoButton(
                                                key: ValueKey(
                                                  'document-${document.id}',
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                    ),
                                                minimumSize: Size.zero,
                                                onPressed: _busy || _restoring
                                                    ? null
                                                    : () async {
                                                        try {
                                                          await _selectDocument(
                                                            document.id,
                                                          );
                                                        } catch (error) {
                                                          _error(error);
                                                        }
                                                      },
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      CupertinoIcons.doc_text,
                                                      size: 16,
                                                      color:
                                                          document.id ==
                                                              workspace.activeId
                                                          ? c.textAccent
                                                          : c.textSecondary,
                                                    ),
                                                    if (expanded) ...[
                                                      const SizedBox(width: 8),
                                                      Expanded(
                                                        child: Text(
                                                          '${document.name}${document.dirty ? ' •' : ''}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                document.id ==
                                                                    workspace
                                                                        .activeId
                                                                ? FontWeight
                                                                      .w600
                                                                : FontWeight
                                                                      .w400,
                                                            color:
                                                                c.textPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (expanded)
                                            Positioned(
                                              right: 0,
                                              top: 0,
                                              bottom: 0,
                                              child: Builder(
                                                builder: (anchor) => CupertinoButton(
                                                  key: ValueKey(
                                                    'document-more-${document.id}',
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                      ),
                                                  minimumSize: Size(
                                                    _isMobile ? 44 : 32,
                                                    _isMobile ? 44 : 32,
                                                  ),
                                                  onPressed: _busy || _restoring
                                                      ? null
                                                      : () {
                                                          final box =
                                                              anchor.findRenderObject()
                                                                  as RenderBox;
                                                          _documentMenu(
                                                            document,
                                                            box.localToGlobal(
                                                              Offset(
                                                                0,
                                                                box.size.height,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                  child: Icon(
                                                    CupertinoIcons.ellipsis,
                                                    size: 18,
                                                    color: c.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
            CupertinoButton(
              key: const Key('sidebar-settings'),
              minimumSize: const Size(44, 24),
              padding: EdgeInsets.only(
                left:
                    12 +
                    (_isMobile ? MobileCutoutArea.controlsOf(context).left : 0),
                right: 12,
              ),
              alignment: Alignment.centerLeft,
              onPressed: _settings,
              child: Row(
                children: [
                  Icon(CupertinoIcons.gear, size: 18, color: c.textSecondary),
                  if (expanded) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _l10n.settings,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
