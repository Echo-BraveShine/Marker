part of '../../main.dart';

extension _HomeView on _MarkerHomeState {
  Widget _buildHome(BuildContext context) {
    final writing = ref.watch(
      workflowPreferencesProvider.select(
        (s) => (
          writing: s.writing,
          smartTyping: s.smartTyping,
          paragraphFocus: s.paragraphFocus,
        ),
      ),
    );
    ref.watch(workbenchEditorProvider);
    final layout = ref.watch(editorLayoutProvider);
    final activeDocumentId = ref.watch(
      workspaceProvider.select((s) => s.activeId),
    );
    final resourceBusy = ref.watch(resourceUiProvider.select((s) => s.busy));
    final sidebarExpanded = ref.watch(sidebarExpandedProvider);
    final c = Theme.of(context).extension<MarkerColors>()!;
    final search = ref.watch(editorSearchHighlightsProvider);
    _configureSearchHighlights(search);
    _controller.colors = c;
    _controller.paragraphFocus = writing.writing && writing.paragraphFocus;
    final highlighting = ref.watch(
      themeProvider.select(
        (s) => (style: s.highlightStyle, enabled: s.highlightEnabled),
      ),
    );
    _controller.highlightStyle = highlighting.style;
    _controller.highlightEnabled = highlighting.enabled;
    final editorStyle = TextStyle(
      fontFamily: MarkerFonts.monospace,
      fontFamilyFallback: MarkerFonts.codeFallback,
      fontSize: _fontSize,
      height: 1.6,
      color: c.textPrimary,
    );
    final rawEditor = LinkedScrollRegion(
      link: _linkedScroll,
      controller: _editorScroll,
      child: KeyedSubtree(
        key: ValueKey(activeDocumentId),
        child: ColoredBox(
          color: c.bgEditor,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final digits = _lineIndex.length.toString().length;
              final numberMeasure = TextPainter(
                text: TextSpan(text: '9' * digits, style: editorStyle),
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(context),
              )..layout();
              final gutterWidth = numberMeasure.width + 8;
              numberMeasure.dispose();
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LineNumberGutter(
                    key: const Key('line-numbers'),
                    controller: _controller,
                    scrollController: _editorScroll,
                    style: editorStyle,
                    index: _lineIndex,
                    editable: _editable,
                    color: c.textTertiary,
                    width: gutterWidth,
                  ),
                  Expanded(
                    child: CupertinoTextField(
                      key: const Key('editor'),
                      contextMenuBuilder: markerTextContextMenu,
                      scrollPadding: EdgeInsets.zero,
                      inputFormatters: writing.smartTyping
                          ? const [MarkdownTypingFormatter()]
                          : const [],
                      controller: _controller,
                      undoController: _undo,
                      focusNode: _focus,
                      onTapOutside: _isMobile ? (_) => _focus.unfocus() : null,
                      readOnly: _busy || _restoring || resourceBusy,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: editorStyle,
                      strutStyle: StrutStyle.fromTextStyle(
                        editorStyle,
                        forceStrutHeight: true,
                      ),
                      scrollController: _editorScroll,
                      minLines: null,
                      decoration: null,
                      padding: MarkerStyle.documentPadding,
                      placeholder: _l10n.startWriting,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    final editor = KeyedSubtree(
      key: _editorMountKey,
      child: Actions(
        actions: <Type, Action<Intent>>{
          PasteTextIntent: CallbackAction<PasteTextIntent>(
            onInvoke: (_) {
              _pasteResourceOrText();
              return null;
            },
          ),
        },
        child: _editorSurface(rawEditor, c, writing: writing.writing),
      ),
    );
    final previewText = ref.watch(previewRenderProvider);
    final previewSignature = (
      previewText,
      _path,
      _serif,
      _imageEpoch,
      Theme.of(context),
      Localizations.localeOf(context),
      ref.watch(mermaidPreviewEnabledProvider),
    );
    if (_mode != 0 && _previewSignature != previewSignature) {
      _previewSignature = previewSignature;
      _previewCache = _buildPreview(
        c: c,
        context: context,
        source: previewText,
      );
    }
    final preview = Padding(
      padding: EdgeInsets.only(
        right: _isMobile ? MobileCutoutArea.insetsOf(context).right : 0,
      ),
      child: MermaidPreload(
        source: previewText,
        dark: Theme.of(context).brightness == Brightness.dark,
        enabled: _mode != 0 && ref.watch(mermaidPreviewEnabledProvider),
        controllers: [_editorScroll, _previewScroll],
        child: _previewCache ?? const SizedBox.shrink(),
      ),
    );
    return CallbackShortcuts(
      bindings: _shortcutBindings(),
      child: Focus(
        focusNode: _workbenchFocus,
        autofocus: true,
        child: _resourceDropZone(
          MobileWorkbenchSurface(
            enabled: _isMobile,
            colors: c,
            editorOnly: _mode == 0,
            child: SafeArea(
              left: !_isMobile,
              right: !_isMobile,
              top: !_isMobile,
              bottom: !_isMobile,
              minimum: _isMobile
                  ? const EdgeInsets.symmetric(horizontal: 16)
                  : EdgeInsets.zero,
              // Android 系统栏已在缩放视口外避让；移动端此处仅保留圆角边距。
              maintainBottomViewPadding: true,
              child: Scaffold(
                backgroundColor: c.bgWindow,
                body: Column(
                  children: [
                    if (desktopWindow &&
                        defaultTargetPlatform == TargetPlatform.macOS)
                      SizedBox(
                        height: 36,
                        child: DragToMoveArea(
                          child: Center(
                            child: Text(
                              '$_name${_dirty ? ' •' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Row(
                        children: [
                          if (!writing.writing) _buildSidebar(),
                          if (sidebarExpanded && !_isMobile)
                            MouseRegion(
                              cursor: SystemMouseCursors.resizeColumn,
                              child: GestureDetector(
                                key: const Key('sidebar-resize'),
                                behavior: HitTestBehavior.opaque,
                                onHorizontalDragUpdate: (details) => ref
                                    .read(themeProvider.notifier)
                                    .setSidebarWidth(
                                      ref.read(themeProvider).sidebarWidth +
                                          details.delta.dx,
                                    ),
                                onHorizontalDragEnd: (_) => ref
                                    .read(themeProvider.notifier)
                                    .persistSidebarWidth(),
                                child: SizedBox(
                                  width: 5,
                                  child: Center(
                                    child: Container(
                                      width: 1,
                                      color: c.separatorSoft,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: Column(
                              children: [
                                if (writing.writing)
                                  _writingBar(c)
                                else
                                  WorkbenchToolbar(
                                    mobile: _isMobile,
                                    undo: _undo,
                                    actions: WorkbenchToolbarActions(
                                      onNew: () => _action(_newFile),
                                      onOpen: () => _action(_open),
                                      onSaveAs: () => _action(() async {
                                        await _save(as: true);
                                      }),
                                      onExport: _exportDocument,
                                      onWriting: _toggleWriting,
                                      onSearch: () =>
                                          _openSearch(replace: true),
                                      onChooseTextColor: _chooseTextColor,
                                      onEquations: () =>
                                          _chooseTemplate(math: true),
                                      onMermaid: () =>
                                          _chooseTemplate(math: false),
                                      onCommand: _runMarkdownCommand,
                                      onViewMode: (value) => _mode = value,
                                    ),
                                  ),
                                if (search.searchVisible)
                                  EditorSearchBar(
                                    editor: _controller,
                                    queryFocus: _searchFocus,
                                    onNext: () => _findMatch(),
                                    onPrevious: () =>
                                        _findMatch(forward: false),
                                    onQuery: () => _findMatch(fromStart: true),
                                    onReplace: _replaceMatch,
                                    onReplaceAll: _replaceAllMatches,
                                    onClose: _closeSearch,
                                  ),
                                _conflictNotice(c),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, size) {
                                      Widget
                                      buildPanes() => MarkerDocumentPanes(
                                        mode: _mode,
                                        ratio: _ratio,
                                        editor: editor,
                                        preview: preview,
                                        divider: size.maxWidth < 560
                                            ? const Divider(height: 1)
                                            : MouseRegion(
                                                cursor: SystemMouseCursors
                                                    .resizeColumn,
                                                child: GestureDetector(
                                                  onDoubleTap: () => _update(
                                                    () => _ratio = .5,
                                                  ),
                                                  onHorizontalDragUpdate: (d) =>
                                                      _update(
                                                        () => _ratio =
                                                            (_ratio +
                                                                    d.delta.dx /
                                                                        (size.maxWidth -
                                                                            8))
                                                                .clamp(.2, .8),
                                                      ),
                                                  child: ColoredBox(
                                                    color: c.bgToolbar,
                                                    child: Center(
                                                      child: Container(
                                                        width: 1,
                                                        color: c.separator,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                      );

                                      final rightSpace =
                                          _mode == 1 && size.maxWidth >= 560
                                          ? (size.maxWidth - 8) * (1 - _ratio)
                                          : size.maxWidth;
                                      return Stack(
                                        children: [
                                          Positioned.fill(child: buildPanes()),
                                          if (layout.toolbarExpanded)
                                            Positioned(
                                              top: 10,
                                              bottom: 10,
                                              right: 10,
                                              width: (rightSpace - 20).clamp(
                                                40.0,
                                                340.0,
                                              ),
                                              child: MarkdownSyntaxPanel(
                                                enabled: !_busy && !_restoring,
                                                onCommand: _runMarkdownCommand,
                                                onClose: () => ref
                                                    .read(
                                                      editorLayoutProvider
                                                          .notifier,
                                                    )
                                                    .update(
                                                      (s) => s.copyWith(
                                                        toolbarExpanded: false,
                                                      ),
                                                    ),
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                WorkbenchStatusBar(
                                  editor: _controller,
                                  lineIndex: _lineIndex,
                                  mobile: _isMobile,
                                  onSave: () => _action(() async {
                                    await _save();
                                  }),
                                  onCancelResource: _resourceWork.cancel,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
