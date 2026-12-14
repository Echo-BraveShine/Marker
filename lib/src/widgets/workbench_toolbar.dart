import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_cutout_area.dart';
import '../providers/editor_provider.dart';
import '../providers/editor_layout_provider.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_fonts.dart';
import '../theme/marker_style.dart';
import 'app_shortcuts.dart';
import 'markdown_commands.dart';
import 'markdown_toolbar_strip.dart';
import 'marker_context_menu.dart';
import 'marker_toolbar_button.dart';

class WorkbenchToolbarActions {
  const WorkbenchToolbarActions({
    required this.onNew,
    required this.onOpen,
    required this.onSaveAs,
    required this.onExport,
    required this.onWriting,
    required this.onSearch,
    required this.onChooseTextColor,
    required this.onEquations,
    required this.onMermaid,
    required this.onCommand,
    required this.onViewMode,
  });
  final VoidCallback onNew,
      onOpen,
      onSaveAs,
      onExport,
      onWriting,
      onSearch,
      onChooseTextColor,
      onEquations,
      onMermaid;
  final ValueChanged<MarkdownCommand> onCommand;
  final ValueChanged<int> onViewMode;
}

/// Owns toolbar layout/subscriptions, but delegates document operations.
class WorkbenchToolbar extends ConsumerWidget {
  const WorkbenchToolbar({
    super.key,
    required this.mobile,
    required this.undo,
    required this.actions,
  });
  final bool mobile;
  final UndoHistoryController undo;
  final WorkbenchToolbarActions actions;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      editorProvider.select((s) => !s.busy && !s.restoring),
    );
    final state = ref.watch(
      editorLayoutProvider.select(
        (s) => (mode: s.mode, toolbarExpanded: s.toolbarExpanded),
      ),
    );
    final mode = state.mode;
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<MarkerColors>()!;
    return ListenableBuilder(
      listenable: undo,
      builder: (context, _) {
        Widget button(
          IconData icon,
          String label,
          VoidCallback action, {
          bool selected = false,
        }) => MarkerToolbarButton(
          label: label,
          selected: selected,
          onPressed:
              !enabled ||
                  (icon == CupertinoIcons.arrow_uturn_left &&
                      !undo.value.canUndo) ||
                  (icon == CupertinoIcons.arrow_uturn_right &&
                      !undo.value.canRedo)
              ? null
              : action,
          child: Icon(icon),
        );
        final labels = [l10n.edit, l10n.split, l10n.preview];
        var segmentWidth = 0.0;
        for (final label in labels) {
          final measure = TextPainter(
            text: TextSpan(
              text: label,
              style: TextStyle(
                fontFamily: MarkerFonts.ui,
                fontFamilyFallback: MarkerFonts.fallback,
                fontSize: 12,
              ),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          segmentWidth += measure.width + 24;
          measure.dispose();
        }
        return Container(
          height: MarkerStyle.toolbarHeight,
          padding: EdgeInsets.only(
            right: mobile ? MobileCutoutArea.controlsOf(context).right : 0,
          ),
          decoration: BoxDecoration(
            color: c.bgToolbar,
            border: Border(bottom: BorderSide(color: c.separatorSoft)),
          ),
          child: LayoutBuilder(
            builder: (context, toolbarSize) {
              final compact = toolbarSize.maxWidth < segmentWidth + 400;
              final modeWidth = math.min(
                segmentWidth + 8,
                math.max(140.0, toolbarSize.maxWidth - (compact ? 276 : 344)),
              );
              return Row(
                children: [
                  button(
                    CupertinoIcons.doc_append,
                    l10n.newDocument,
                    actions.onNew,
                  ),
                  button(
                    CupertinoIcons.folder,
                    l10n.openDocument,
                    actions.onOpen,
                  ),
                  button(
                    CupertinoIcons.square_arrow_down_on_square,
                    l10n.saveAs,
                    actions.onSaveAs,
                  ),
                  if (documentExportEnabled)
                    button(
                      CupertinoIcons.square_arrow_up,
                      l10n.exportButton,
                      actions.onExport,
                    ),
                  Container(
                    width: 1,
                    height: MarkerStyle.toolbarDividerHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    color: c.separatorSoft,
                  ),
                  if (compact)
                    Builder(
                      builder: (anchor) => button(
                        CupertinoIcons.ellipsis,
                        l10n.message(AppMessage.more),
                        () async {
                          final box = anchor.findRenderObject()! as RenderBox;
                          final action = await showMarkerContextMenu(
                            context: context,
                            position: box.localToGlobal(
                              Offset(0, box.size.height),
                            ),
                            entries: [
                              (
                                'writing',
                                l10n.message(AppMessage.writingMode),
                                CupertinoIcons.pencil,
                              ),
                              if (undo.value.canUndo)
                                (
                                  'undo',
                                  l10n.undo,
                                  CupertinoIcons.arrow_uturn_left,
                                ),
                              if (undo.value.canRedo)
                                (
                                  'redo',
                                  l10n.redo,
                                  CupertinoIcons.arrow_uturn_right,
                                ),
                            ],
                          );
                          if (!context.mounted) return;
                          if (action == 'writing') actions.onWriting();
                          if (action == 'undo') undo.undo();
                          if (action == 'redo') undo.redo();
                        },
                      ),
                    )
                  else ...[
                    button(
                      CupertinoIcons.pencil,
                      l10n.message(AppMessage.writingMode),
                      actions.onWriting,
                    ),
                    button(
                      CupertinoIcons.arrow_uturn_left,
                      l10n.undo,
                      undo.undo,
                    ),
                    button(
                      CupertinoIcons.arrow_uturn_right,
                      l10n.redo,
                      undo.redo,
                    ),
                  ],
                  button(
                    CupertinoIcons.search,
                    l10n.findAndReplace,
                    actions.onSearch,
                  ),
                  Container(
                    width: 1,
                    height: MarkerStyle.toolbarDividerHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    color: c.separatorSoft,
                  ),
                  Expanded(
                    child: MarkdownToolbarStrip(
                      enabled: enabled,
                      onCommand: actions.onCommand,
                      onChooseTextColor: actions.onChooseTextColor,
                      onEquations: actions.onEquations,
                      onMermaid: actions.onMermaid,
                      trailing: button(
                        state.toolbarExpanded
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        l10n.allMarkdownSyntax,
                        () => ref
                            .read(editorLayoutProvider.notifier)
                            .update(
                              (s) => s.copyWith(
                                toolbarExpanded: !s.toolbarExpanded,
                              ),
                            ),
                        selected: state.toolbarExpanded,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        // Reserve readable localized labels before filling syntax.
                        minWidth: modeWidth,
                        maxWidth: modeWidth,
                      ),
                      child: CupertinoSlidingSegmentedControl<int>(
                        proportionalWidth: true,
                        groupValue: mode,
                        children: {
                          0: Text(
                            l10n.edit,
                            style: const TextStyle(fontSize: 12),
                          ),
                          1: Text(
                            l10n.split,
                            style: const TextStyle(fontSize: 12),
                          ),
                          2: Text(
                            l10n.preview,
                            style: const TextStyle(fontSize: 12),
                          ),
                        },
                        onValueChanged: (v) {
                          if (v != null) actions.onViewMode(v);
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
