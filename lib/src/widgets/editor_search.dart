import '../l10n/message_catalog.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/editor_search_state_provider.dart';
import '../theme/marker_colors.dart';

export 'editor_search_engine.dart';
import '../providers/editor_search_provider.dart';

class EditorSearchBar extends ConsumerStatefulWidget {
  const EditorSearchBar({
    super.key,
    required this.editor,
    required this.queryFocus,
    required this.onNext,
    required this.onPrevious,
    required this.onQuery,
    required this.onReplace,
    required this.onReplaceAll,
    required this.onClose,
  });
  final TextEditingController editor;
  final FocusNode queryFocus;
  final VoidCallback onNext,
      onPrevious,
      onQuery,
      onReplace,
      onReplaceAll,
      onClose;
  @override
  ConsumerState<EditorSearchBar> createState() => _EditorSearchBarState();
}

class _EditorSearchBarState extends ConsumerState<EditorSearchBar> {
  late final TextEditingController _query, _replacement;
  @override
  void initState() {
    super.initState();
    final state = ref.read(editorSearchStateProvider);
    _query = TextEditingController(text: state.searchQuery);
    _replacement = TextEditingController(text: state.replacement);
    widget.editor.addListener(_editorChanged);
    ref.listenManual(editorSearchStateProvider, (_, next) {
      _syncInput(_query, next.searchQuery);
      _syncInput(_replacement, next.replacement);
    });
  }

  void _editorChanged() {
    if (mounted) setState(() {});
  }

  void _syncInput(TextEditingController input, String text) {
    // User typing already updated the input; keep its composing range/selection.
    if (input.text == text) return;
    input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void didUpdateWidget(covariant EditorSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editor != widget.editor) {
      oldWidget.editor.removeListener(_editorChanged);
      widget.editor.addListener(_editorChanged);
    }
  }

  @override
  void dispose() {
    widget.editor.removeListener(_editorChanged);
    _query.dispose();
    _replacement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorSearchStateProvider);
    final c = Theme.of(context).extension<MarkerColors>()!;
    final zh = Localizations.localeOf(context).toLanguageTag();
    final request = (
      text: widget.editor.text,
      query: state.searchQuery,
      caseSensitive: state.searchCaseSensitive,
      regex: state.searchRegex,
      wholeWord: state.searchWholeWord,
    );
    final result = ref.watch(editorSearchResultsProvider(request));
    final matches = result.asData?.value ?? const <EditorSearchHit>[];
    final current = matches.indexWhere(
      (m) =>
          m.start == widget.editor.selection.start &&
          m.end == widget.editor.selection.end,
    );
    Widget icon(
      IconData icon,
      String tooltip,
      VoidCallback action, {
      Key? key,
    }) => Tooltip(
      message: tooltip,
      child: CupertinoButton(
        key: key,
        minimumSize: const Size(28, 28),
        padding: const EdgeInsets.all(4),
        onPressed: action,
        child: Icon(icon, size: 15, color: c.textSecondary),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 440;
        final options = <Widget>[
          for (final option in [
            (
              label: '.*',
              key: const Key('search-regex'),
              selected: state.searchRegex,
              title: AppMessage.searchRegex,
            ),
            (
              label: 'W',
              key: const Key('search-whole-word'),
              selected: state.searchWholeWord,
              title: AppMessage.searchWholeWord,
            ),
            (
              label: 'Aa',
              key: const Key('search-case-sensitive'),
              selected: state.searchCaseSensitive,
              title: AppMessage.searchCaseSensitive,
            ),
          ])
            Tooltip(
              message: messageForLanguage(zh, option.title),
              child: CupertinoButton(
                key: option.key,
                minimumSize: const Size(28, 28),
                padding: EdgeInsets.zero,
                onPressed: () {
                  ref
                      .read(editorSearchStateProvider.notifier)
                      .update(
                        (s) => switch (option.title) {
                          AppMessage.searchRegex => s.copyWith(
                            searchRegex: !s.searchRegex,
                          ),
                          AppMessage.searchWholeWord => s.copyWith(
                            searchWholeWord: !s.searchWholeWord,
                          ),
                          _ => s.copyWith(
                            searchCaseSensitive: !s.searchCaseSensitive,
                          ),
                        },
                      );
                  widget.onQuery();
                },
                child: Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: option.selected
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: option.selected ? c.textAccent : c.textSecondary,
                  ),
                ),
              ),
            ),
        ];
        return Container(
          key: const Key('editor-search-bar'),
          color: c.bgToolbar,
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Column(
            children: [
              Row(
                children: [
                  icon(
                    state.replaceVisible
                        ? CupertinoIcons.chevron_down
                        : CupertinoIcons.chevron_right,
                    messageForLanguage(
                      Localizations.localeOf(context).toLanguageTag(),
                      AppMessage.replace,
                    ),
                    () => ref
                        .read(editorSearchStateProvider.notifier)
                        .update(
                          (s) => s.copyWith(replaceVisible: !s.replaceVisible),
                        ),
                  ),
                  Expanded(
                    child: CupertinoTextField(
                      key: const Key('search-query'),
                      focusNode: widget.queryFocus,
                      controller: _query,
                      autofocus: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      placeholder: messageForLanguage(
                        Localizations.localeOf(context).toLanguageTag(),
                        AppMessage.findText,
                      ),
                      style: TextStyle(fontSize: 12, color: c.textPrimary),
                      onChanged: (value) {
                        ref
                            .read(editorSearchStateProvider.notifier)
                            .update((s) => s.copyWith(searchQuery: value));
                        widget.onQuery();
                      },
                      onSubmitted: (_) => widget.onNext(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${current < 0 ? 0 : current + 1}/${matches.length}',
                    style: TextStyle(fontSize: 11, color: c.textSecondary),
                  ),
                  if (!compact) ...options,
                  icon(
                    CupertinoIcons.chevron_up,
                    messageForLanguage(
                      Localizations.localeOf(context).toLanguageTag(),
                      AppMessage.previous,
                    ),
                    widget.onPrevious,
                    key: const Key('search-previous'),
                  ),
                  icon(
                    CupertinoIcons.chevron_down,
                    messageForLanguage(
                      Localizations.localeOf(context).toLanguageTag(),
                      AppMessage.next,
                    ),
                    widget.onNext,
                    key: const Key('search-next'),
                  ),
                  icon(
                    CupertinoIcons.xmark,
                    messageForLanguage(
                      Localizations.localeOf(context).toLanguageTag(),
                      AppMessage.closeSearch,
                    ),
                    widget.onClose,
                    key: const Key('search-close'),
                  ),
                ],
              ),
              if (compact)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: options,
                ),
              if (result.hasError)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    messageForLanguage(
                      zh,
                      result.error is FormatException
                          ? AppMessage.invalidSearchPattern
                          : AppMessage.searchTooComplex,
                    ),
                    style: TextStyle(fontSize: 11, color: c.textSecondary),
                  ),
                ),
              if (state.replaceVisible)
                Padding(
                  padding: const EdgeInsets.only(top: 5, left: 28),
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoTextField(
                          key: const Key('search-replacement'),
                          controller: _replacement,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          placeholder: messageForLanguage(
                            zh,
                            AppMessage.replaceWith,
                          ),
                          style: TextStyle(fontSize: 12, color: c.textPrimary),
                          onChanged: (value) => ref
                              .read(editorSearchStateProvider.notifier)
                              .update((s) => s.copyWith(replacement: value)),
                        ),
                      ),
                      CupertinoButton(
                        key: const Key('replace-current'),
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        onPressed: matches.isEmpty ? null : widget.onReplace,
                        child: compact
                            ? Tooltip(
                                message: messageForLanguage(
                                  zh,
                                  AppMessage.replace,
                                ),
                                child: Icon(
                                  CupertinoIcons.arrow_turn_down_right,
                                  size: 16,
                                  semanticLabel: messageForLanguage(
                                    zh,
                                    AppMessage.replace,
                                  ),
                                ),
                              )
                            : Text(
                                messageForLanguage(
                                  Localizations.localeOf(
                                    context,
                                  ).toLanguageTag(),
                                  AppMessage.replace,
                                ),
                                style: const TextStyle(fontSize: 12),
                              ),
                      ),
                      CupertinoButton(
                        key: const Key('replace-all'),
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        onPressed: matches.isEmpty ? null : widget.onReplaceAll,
                        child: compact
                            ? Tooltip(
                                message: messageForLanguage(
                                  zh,
                                  AppMessage.replaceAll,
                                ),
                                child: Icon(
                                  CupertinoIcons.arrow_2_squarepath,
                                  size: 16,
                                  semanticLabel: messageForLanguage(
                                    zh,
                                    AppMessage.replaceAll,
                                  ),
                                ),
                              )
                            : Text(
                                messageForLanguage(
                                  Localizations.localeOf(
                                    context,
                                  ).toLanguageTag(),
                                  AppMessage.replaceAll,
                                ),
                                style: const TextStyle(fontSize: 12),
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
