part of '../../main.dart';

extension _HomeWriting on _MarkerHomeState {
  Widget _editorSurface(
    Widget content,
    MarkerColors colors, {
    required bool writing,
  }) => ColoredBox(
    color: colors.bgEditor,
    child: Padding(
      padding: EdgeInsets.only(
        left: _isMobile && writing
            ? MobileCutoutArea.insetsOf(context).left
            : 0,
        right: _isMobile && _mode != 1
            ? MobileCutoutArea.insetsOf(context).right
            : 0,
      ),
      child: content,
    ),
  );

  void _toggleWriting() {
    final preferences = ref.read(workflowPreferencesProvider.notifier);
    preferences.update((s) => s.copyWith(writing: !s.writing));
    ref
        .read(editorLayoutProvider.notifier)
        .update((s) => s.copyWith(toolbarExpanded: false));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isMobile) {
        _workbenchFocus.requestFocus();
      } else {
        _focus.requestFocus();
      }
    });
  }

  void _centerWritingCaret() {
    final settings = ref.read(workflowPreferencesProvider);
    if (!settings.writing ||
        !settings.typewriter ||
        !_controller.selection.isValid) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editorScroll.hasClients) return;
      final editable = _editable();
      if (editable == null || !editable.hasSize) return;
      final caret = editable.getLocalRectForCaret(
        TextPosition(offset: _controller.selection.extentOffset),
      );
      final target =
          (_editorScroll.offset + caret.top - editable.size.height * .42).clamp(
            0.0,
            _editorScroll.position.maxScrollExtent,
          );
      if ((target - _editorScroll.offset).abs() > 1) {
        _editorScroll.jumpTo(target);
      }
    });
  }

  Widget _writingBar(MarkerColors colors) {
    final settings = ref.watch(
      workflowPreferencesProvider.select(
        (s) => (typewriter: s.typewriter, paragraphFocus: s.paragraphFocus),
      ),
    );
    Widget control(
      Key key,
      IconData icon,
      AppMessage label,
      bool selected,
      VoidCallback action,
    ) => Tooltip(
      message: _l10n.message(label),
      child: CupertinoButton(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(44, 36),
        onPressed: action,
        child: Icon(
          icon,
          size: 17,
          color: selected ? colors.textAccent : colors.textSecondary,
        ),
      ),
    );
    return Container(
      color: colors.bgToolbar,
      padding: EdgeInsets.only(
        left: _isMobile ? MobileCutoutArea.controlsOf(context).left : 0,
        right: _isMobile ? MobileCutoutArea.controlsOf(context).right : 0,
      ),
      child: Row(
        children: [
          control(
            const Key('exit-writing-mode'),
            CupertinoIcons.arrow_left,
            AppMessage.writingMode,
            true,
            _toggleWriting,
          ),
          Expanded(
            child: Text(
              _l10n.message(AppMessage.writingMode),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
          ),
          control(
            const Key('typewriter-scroll'),
            CupertinoIcons.arrow_up_arrow_down,
            AppMessage.typewriterScroll,
            settings.typewriter,
            () => ref
                .read(workflowPreferencesProvider.notifier)
                .update((s) => s.copyWith(typewriter: !s.typewriter)),
          ),
          control(
            const Key('paragraph-focus'),
            CupertinoIcons.text_alignleft,
            AppMessage.paragraphFocus,
            settings.paragraphFocus,
            () => ref
                .read(workflowPreferencesProvider.notifier)
                .update((s) => s.copyWith(paragraphFocus: !s.paragraphFocus)),
          ),
        ],
      ),
    );
  }
}
