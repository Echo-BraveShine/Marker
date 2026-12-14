part of '../../main.dart';

class MarkerHome extends ConsumerStatefulWidget {
  const MarkerHome({super.key});
  @override
  ConsumerState<MarkerHome> createState() => _MarkerHomeState();
}

class _MarkerHomeState extends ConsumerState<MarkerHome>
    with WindowListener, WidgetsBindingObserver {
  final _drafts = DraftStore();
  final _documentsScroll = ScrollController();

  Timer? _draftTimer;
  Timer? _sessionTimer;
  late final DocumentSessions _documentSessions;
  String? _loadedDocumentId;
  String? _sessionMobileRoot;
  bool _restoringDocumentSession = false;
  int _sessionRestoreSerial = 0;

  Timer? _diskTimer;
  bool _syncingDisk = false;
  bool _closeRequested = false;
  Completer<void>? _diskSyncCompletion;

  Timer? _toastTimer;

  OverlayEntry? _toastEntry;

  bool get _restoring => ref.read(editorProvider).restoring;

  set _restoring(bool value) => ref
      .read(editorProvider.notifier)
      .update((s) => s.copyWith(restoring: value));

  bool get _sidebar => ref.read(sidebarExpandedProvider);

  set _sidebar(bool value) =>
      unawaited(ref.read(themeProvider.notifier).setSidebarExpanded(value));

  String? _lastDraftText;

  bool _switchingDocument = false;

  final _pendingOpenFiles = <String>[];
  final _pendingMobileFiles = <MobileOpenFile>[];
  final _receivedMobileTokens = <String>{};
  MobileOpenFiles? _mobileOpenFiles;

  static const _filesChannel = MethodChannel('marker/files');

  WorkspaceNotifier get _workspace => ref.read(workspaceProvider.notifier);

  final _controller = MarkdownEditingController(text: defaultMarkdown);

  final _focus = FocusNode();
  final _workbenchFocus = FocusNode(debugLabel: 'Marker workbench');

  final _lineIndex = LineNumberIndex();

  String? _anchorSource;
  List<int> _anchorLines = [];
  Object? _editorAnchorSignature;
  List<double> _editorAnchorOffsets = [];
  final _contentScrollMap = MarkdownScrollMap();
  Widget? _previewCache;

  Object? _previewSignature;

  late final PreviewRenderController _previewRender;
  String? _lastWindowTitle;
  int _imageEpoch = 0;
  int _previewLayoutSerial = 0;

  RenderEditable? _editable() => _focus.context
      ?.findAncestorStateOfType<EditableTextState>()
      ?.renderEditable;

  final _searchFocus = FocusNode();
  int _searchNavigationSerial = 0;

  final _editorScroll = ScrollController();

  final _previewScroll = ScrollController();

  final _undo = EditorUndoController();
  final _editorMountKey = GlobalKey();

  final _previewAnchors = MarkdownScrollAnchors();
  bool _outlineTrackingScheduled = false, _outlineFromPreview = false;
  bool _outlineNavigating = false;
  int _outlineNavigationSerial = 0;
  late final LinkedScroll _linkedScroll;

  String? get _path => ref.read(editorProvider).path;

  set _path(String? value) =>
      ref.read(editorProvider.notifier).update((s) => s.copyWith(path: value));

  String get _saved => ref.read(editorProvider).saved;

  set _saved(String value) =>
      ref.read(editorProvider.notifier).update((s) => s.copyWith(saved: value));

  double get _fontSize => ref.read(editorLayoutProvider).fontSize;

  set _fontSize(double value) => ref
      .read(editorLayoutProvider.notifier)
      .update((s) => s.copyWith(fontSize: value));

  bool get _serif => ref.read(editorLayoutProvider).serif;

  set _serif(bool value) => ref
      .read(editorLayoutProvider.notifier)
      .update((s) => s.copyWith(serif: value));

  int get _mode => ref.read(workflowPreferencesProvider).writing
      ? 0
      : ref.read(editorLayoutProvider).mode;

  set _mode(int value) {
    if (value != 0) {
      ref
          .read(previewRenderProvider.notifier)
          .request(_controller.text, immediate: true);
    }
    if (_mode != value) {
      // Reset linked scroll when mode changes to prevent stale sync
      _linkedScroll.reset();
    }
    ref
        .read(editorLayoutProvider.notifier)
        .update((s) => s.copyWith(mode: value));
  }

  double get _ratio => ref.read(editorLayoutProvider).ratio;

  set _ratio(double value) => ref
      .read(editorLayoutProvider.notifier)
      .update((s) => s.copyWith(ratio: value));

  bool get _busy => ref.read(editorProvider).busy;

  set _busy(bool value) =>
      ref.read(editorProvider.notifier).update((s) => s.copyWith(busy: value));

  bool get _isMobile => mobileWindow;

  bool get _zh => _l10n.locale.languageCode == 'zh';
  String get _languageTag => _l10n.languageTag;

  bool get _dirty => _controller.text != _saved;

  String get _name => _path?.split(RegExp(r'[/\\]')).last ?? 'Untitled.md';

  AppLocalizations get _l10n => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(autosaveProvider);
    _previewRender = ref.read(previewRenderProvider.notifier);
    _documentSessions = ref.read(documentSessionsProvider.notifier);
    ref.listenManual(previewRenderProvider, (previous, next) {
      if (previous != next) _preservePreviewPosition();
    });
    ref.read(workflowPreferencesProvider);
    ref.listenManual(workspaceProvider, (previous, next) {
      if (!mounted) return;
      if (!_restoring &&
          previous != null &&
          previous.documents.length != next.documents.length) {
        _documentSessions.retain(next.documents.map((d) => d.id).toSet());
        unawaited(_documentSessions.save().catchError((Object _) {}));
      }
      if (previous?.activeId != next.activeId) {
        ref.read(outlineViewportOffsetProvider.notifier).set(null);
      }
      final active = next.documents
          .where((d) => d.id == next.activeId)
          .firstOrNull;
      if (active != null && active.path == _path && active.saved != _saved) {
        _saved = active.saved;
      }
    });
    _undo.bind(
      _focus,
      canEdit: () =>
          mounted &&
          !_busy &&
          !_restoring &&
          !ref.read(resourceUiProvider).busy,
    );
    _controller.addListener(_changed);
    FocusManager.instance.addEarlyKeyEventHandler(_handleSyntaxEscape);
    FocusManager.instance.addEarlyKeyEventHandler(_handleNavigationKey);
    _linkedScroll = LinkedScroll(
      _editorScroll,
      _previewScroll,
      enabled: () => mounted && _mode == 1,
      mapOffset: _mapContentScroll,
    );
    ref.listenManual(workflowPreferencesProvider.select((s) => s.writing), (
      _,
      writing,
    ) {
      if (writing) {
        _previewRender.cancelPending();
      } else if (_mode != 0) {
        _previewRender.request(_controller.text, immediate: true);
      }
    });
    _editorScroll.addListener(() {
      _trackOutline(false);
      _scheduleDocumentSession();
    });
    _previewScroll.addListener(() {
      _trackOutline(true);
      _scheduleDocumentSession();
    });
    ref.listenManual(editorLayoutProvider.select((s) => s.mode), (_, mode) {
      if (mode == 0) {
        ref.read(previewRenderProvider.notifier).cancelPending();
      } else {
        ref
            .read(previewRenderProvider.notifier)
            .request(_controller.text, immediate: true);
      }
      _trackOutline(_mode == 2);
      _scheduleDocumentSession();
    });
    ref.listenManual(
      editorProvider.select((s) => (s.markdown, s.path, s.cursorLine)),
      (_, _) {
        ref.read(outlineViewportOffsetProvider.notifier).set(null);
      },
    );
    if (!desktopWindow && !mobileWindow) {
      Future.microtask(() => ref.read(themeProvider.notifier).init());
    }
    if (desktopWindow) windowManager.addListener(this);
    _restore();
    _connectExternalFiles();
    _diskTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(_syncDeletedDocuments());
    });
  }

  KeyEventResult _handleSyntaxEscape(KeyEvent event) {
    if (mounted &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        ref.read(editorLayoutProvider).toolbarExpanded) {
      ref
          .read(editorLayoutProvider.notifier)
          .update((s) => s.copyWith(toolbarExpanded: false));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleNavigationKey(KeyEvent event) {
    if (!mounted) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!_focus.hasFocus || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return KeyEventResult.ignored;
    }

    final keyboard = HardwareKeyboard.instance;
    if (event.logicalKey == LogicalKeyboardKey.tab &&
        !keyboard.isControlPressed &&
        !keyboard.isMetaPressed &&
        !keyboard.isAltPressed &&
        !_busy &&
        !_restoring &&
        !ref.read(resourceUiProvider).busy) {
      final next = indentMarkdownSelection(
        _controller.value,
        outdent: keyboard.isShiftPressed,
      );
      if (next != _controller.value) _controller.value = next;
      return KeyEventResult.handled;
    }

    // Map intentional navigation keys - transfer ownership for editor caret movement
    const navigationKeys = <LogicalKeyboardKey>[
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.home,
      LogicalKeyboardKey.end,
      LogicalKeyboardKey.pageUp,
      LogicalKeyboardKey.pageDown,
    ];

    if (navigationKeys.contains(event.logicalKey)) {
      // Transfer control to editor for this intentional navigation gesture
      _linkedScroll.takeEditorControl();
      // Observe navigation without consuming the key intended for EditableText.
      return KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  void _update(VoidCallback change) => change();

  void _snapshot() {
    _captureDocumentSession();
    if (_workspace.active == null && _controller.text.isNotEmpty) {
      _workspace.add(text: _controller.text, saved: _saved, path: _path);
    } else {
      _workspace.snapshot(_controller.text, _saved, _path);
    }
  }

  Future<void> _persist() async {
    _draftTimer?.cancel();
    _snapshot();
    await _workspace.persist();
    await _documentSessions.save();
    await _drafts.write(_controller.text, _saved, _path);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(folderEntriesProvider);
    }
    _handleAutosaveLifecycle(state);
  }

  @override
  void onWindowClose() {
    if (_busy) {
      _closeRequested = true;
      return;
    }
    _closeRequested = false;
    _action(() async {
      _snapshot();
      final originalId = ref.read(workspaceProvider).activeId;
      final ids = ref
          .read(workspaceProvider)
          .documents
          .where((d) => d.dirty)
          .map((d) => d.id)
          .toList();
      for (final id in ids) {
        _snapshot();
        _workspace.select(id);
        _loadActive();
        if (!mounted || !await _confirm()) return;
        // Keep only the saved baseline when the user discards at exit.
        _workspace.snapshot(_saved, _saved, _path);
        _loadActive();
      }
      if (ids.isNotEmpty && originalId != null) {
        _workspace.select(originalId);
        _loadActive();
      }
      _draftTimer?.cancel();
      await _workspace.persist();
      await _documentSessions.save();
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        await const MethodChannel(
          'marker/lifecycle',
        ).invokeMethod<void>('quit');
      } else {
        // Persistence/confirmation succeeded; hide before native plugin teardown.
        await windowManager.hide();
        await windowManager.destroy();
      }
    });
  }

  @override
  void dispose() {
    _previewRender.cancelPending();
    unawaited(_mobileOpenFiles?.disconnect() ?? Future<void>.value());
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeEarlyKeyEventHandler(_handleSyntaxEscape);
    FocusManager.instance.removeEarlyKeyEventHandler(_handleNavigationKey);
    _draftTimer?.cancel();
    _diskTimer?.cancel();
    if (desktopWindow &&
        [
          TargetPlatform.macOS,
          TargetPlatform.windows,
          TargetPlatform.linux,
        ].contains(defaultTargetPlatform)) {
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        _filesChannel.setMethodCallHandler(null);
      }
    }
    if (desktopWindow) windowManager.removeListener(this);
    _toastTimer?.cancel();
    _toastEntry?.remove();
    _toastEntry?.dispose();
    _sessionTimer?.cancel();
    _sessionRestoreSerial++;
    _documentsScroll.dispose();
    _controller.dispose();
    _undo.dispose();
    _focus.dispose();
    _workbenchFocus.dispose();
    _searchFocus.dispose();
    _linkedScroll.dispose();
    _editorScroll.dispose();
    _previewScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _buildHome(context);
}
