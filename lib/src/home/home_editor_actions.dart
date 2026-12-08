part of '../../main.dart';

extension _HomeEditorActions on _MarkerHomeState {
  void _openSearch({bool replace = false}) {
    ref
        .read(editorProvider.notifier)
        .update(
          (s) => s.copyWith(
            searchVisible: true,
            replaceVisible: replace,
            mode: s.mode == 2 ? 1 : s.mode,
          ),
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    _searchNavigationSerial++;
    ref
        .read(editorProvider.notifier)
        .update((s) => s.copyWith(searchVisible: false));
    _focus.requestFocus();
  }

  EditorSearchRequest get _searchRequest {
    final s = ref.read(editorProvider);
    return (
      text: _controller.text,
      query: s.searchQuery,
      caseSensitive: s.searchCaseSensitive,
      regex: s.searchRegex,
      wholeWord: s.searchWholeWord,
    );
  }

  Future<List<EditorSearchHit>?> _searchHits(
    EditorSearchRequest request,
  ) async {
    final id = _workspace.active?.id;
    final subscription = ref.listenManual(
      editorSearchResultsProvider(request),
      (_, _) {},
    );
    try {
      final hits = await ref.read(editorSearchResultsProvider(request).future);
      if (!mounted ||
          request != _searchRequest ||
          id != _workspace.active?.id) {
        return null;
      }
      return hits;
    } catch (_) {
      return null;
    } finally {
      subscription.close();
    }
  }

  Future<void> _findMatch({bool forward = true, bool fromStart = false}) async {
    final serial = ++_searchNavigationSerial;
    final matches = await _searchHits(_searchRequest);
    if (matches == null ||
        matches.isEmpty ||
        serial != _searchNavigationSerial) {
      return;
    }
    final selection = _controller.selection;
    final position = selection.isValid
        ? (forward ? selection.end : selection.start)
        : 0;
    final match = fromStart
        ? matches.first
        : forward
        ? matches.where((m) => m.start >= position).firstOrNull ?? matches.first
        : matches.where((m) => m.end <= position).lastOrNull ?? matches.last;
    _linkedScroll.takeEditorControl();
    _controller.selection = TextSelection(
      baseOffset: match.start,
      extentOffset: match.end,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != _searchNavigationSerial) return;
      _focus.context
          ?.findAncestorStateOfType<EditableTextState>()
          ?.bringIntoView(TextPosition(offset: match.start));
    });
  }

  Future<void> _replaceMatch() async {
    if (_busy || _restoring) return;
    final request = _searchRequest;
    final matches = await _searchHits(request);
    if (matches == null) return;
    final selection = _controller.selection;
    final match = matches
        .where((m) => m.start == selection.start && m.end == selection.end)
        .firstOrNull;
    if (match == null) {
      await _findMatch(fromStart: true);
      return;
    }
    final replacement = editorReplacement(
      match,
      ref.read(editorProvider).replacement,
      regex: request.regex,
    );
    _controller.value = TextEditingValue(
      text: _controller.text.replaceRange(match.start, match.end, replacement),
      selection: TextSelection.collapsed(
        offset: match.start + replacement.length,
      ),
    );
    await _findMatch();
  }

  Future<void> _replaceAllMatches() async {
    if (_busy || _restoring) return;
    final request = _searchRequest;
    final replacement = ref.read(editorProvider).replacement;
    final id = _workspace.active?.id;
    final value = _controller.value;
    final matches = await _searchHits(request);
    if (!mounted || matches == null || matches.isEmpty) return;
    if (request.regex || request.wholeWord) {
      String excerpt(String text) =>
          text.length > 200 ? '${text.substring(0, 200)}…' : text;
      final confirmed = await showMarkerDialog<bool>(
        context: context,
        builder: (context) => MarkerDialog(
          key: const Key('replace-preview-panel'),
          title: Text('${_l10n.preview} · ${matches.length}'),
          width: 560,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final hit in matches.take(20))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${excerpt(request.text.substring(hit.start, hit.end))} → ${excerpt(editorReplacement(hit, replacement, regex: request.regex))}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (matches.length > 20) const Text('…'),
            ],
          ),
          actions: [
            MarkerDialogButton(
              key: const Key('replace-all-confirm'),
              primary: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(_l10n.message(AppMessage.replaceAll)),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (request != _searchRequest ||
        id != _workspace.active?.id ||
        replacement != ref.read(editorProvider).replacement ||
        _busy) {
      return;
    }
    _controller.value = applyEditorReplacements(
      value,
      matches,
      replacement,
      regex: request.regex,
    );
  }

  Map<ShortcutActivator, VoidCallback> _shortcutBindings() {
    void command(String label) => _runMarkdownCommand(
      markdownCommandGroups.values
          .expand((items) => items)
          .firstWhere((c) => c.label == label),
    );
    final actions = <String, VoidCallback>{
      'new': () => _action(_newFile),
      'open': () => _action(_open),
      'save': () => _action(() async {
        await _save();
      }),
      if (documentExportEnabled) 'export': _exportDocument,
      'saveAs': () => _action(() async {
        await _save(as: true);
      }),
      'close': () {
        final id = ref.read(workspaceProvider).activeId;
        if (id != null) _action(() => _closeDocument(id));
      },
      'quickOpen': _quickOpenDocument,
      'find': () => _openSearch(),
      'replace': () => _openSearch(replace: true),
      'next': () => _findMatch(),
      'previous': () => _findMatch(forward: false),
      'bold': () => command('粗体'),
      'italic': () => command('斜体'),
      'code': () => command('行内代码'),
      'strike': () => command('删除线'),
      'editor': () => _mode = 0,
      'split': () => _mode = 1,
      'preview': () => _mode = 2,
      'sidebar': () => _sidebar = !_sidebar,
      'syntax': () => ref
          .read(editorProvider.notifier)
          .update((s) => s.copyWith(toolbarExpanded: !s.toolbarExpanded)),
      'settings': _settings,
      'writing': _toggleWriting,
      'quit': () {
        if (desktopWindow) onWindowClose();
      },
    };
    return {
      for (final shortcut in appShortcuts.where((s) => !s.native))
        shortcut.activator(defaultTargetPlatform): actions[shortcut.id]!,
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (ref.read(workflowPreferencesProvider).writing) {
          _toggleWriting();
        } else if (ref.read(editorProvider).searchVisible) {
          _closeSearch();
        } else {
          ref
              .read(editorProvider.notifier)
              .update((s) => s.copyWith(toolbarExpanded: false));
        }
      },
    };
  }

  void _insertCommand(MarkdownCommand command) {
    if (_busy || _restoring) return;
    _controller.value = command.apply(_controller.value);
    _focus.requestFocus();
  }

  void _runMarkdownCommand(MarkdownCommand command) {
    if (command.label == 'Mermaid') {
      _chooseTemplate(math: false);
    } else if (command.label == '行内公式' || command.label == '块公式') {
      _chooseTemplate(math: true);
    } else if (command.label == '图片') {
      _importPictures();
    } else if (command.label == '文字颜色') {
      _chooseTextColor();
    } else {
      _insertCommand(command);
    }
  }

  Future<void> _chooseTextColor() async {
    if (_busy || _restoring) return;
    final original = _controller.value;
    final color = await showMarkerDialog<String>(
      context: context,
      builder: (_) => const TextColorPicker(),
    );
    if (!mounted || color == null) return;
    _controller.value = MarkdownCommand(
      '文字颜色',
      '<span style="color:$color">',
      '</span>',
      _l10n.textColor,
    ).apply(original);
    _focus.requestFocus();
  }

  Future<void> _chooseTemplate({required bool math}) async {
    if (_busy || _restoring) return;
    final original = _controller.value;
    final templates = math ? mathTemplates : mermaidTemplates;
    final template = await showMarkerDialog<MarkdownTemplate>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        final c = Theme.of(context).extension<MarkerColors>()!;
        return MarkerDialog(
          title: Text(math ? _l10n.equationTemplates : _l10n.mermaidTemplates),
          width: 560,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _l10n.message(
                  AppMessage
                      .chooseATemplateToInsertSelectedTextReplacesTheSample,
                ),
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
              const SizedBox(height: 12),
              for (final item in templates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: c.bgEditor,
                      border: Border.all(color: c.separatorSoft),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: CupertinoButton(
                      key: ValueKey('template-${item.id}'),
                      alignment: Alignment.centerLeft,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.all(12),
                      onPressed: () => Navigator.pop(context, item),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.labelFor(_languageTag),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.source,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: MarkerFonts.monospace,
                                fontFamilyFallback: MarkerFonts.codeFallback,
                                fontSize: 11,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          actions: [],
        );
      },
    );
    if (!mounted || template == null) return;
    _controller.value = template.command.apply(original);
    _focus.requestFocus();
  }
}
