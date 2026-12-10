import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../export/document_exporter.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_cutout_area.dart';
import '../providers/autosave_provider.dart';
import '../providers/editor_provider.dart';
import '../providers/workflow_preferences.dart';
import '../providers/workspace_provider.dart';
import '../resources/resource_provider.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_fonts.dart';
import 'line_number_gutter.dart';
import 'marker_save_status.dart';

/// Owns footer subscriptions; text, selection and progress updates stay here.
/// Controllers remain owned by the editor so focus and undo history survive.
class WorkbenchStatusBar extends ConsumerWidget {
  const WorkbenchStatusBar({
    super.key,
    required this.editor,
    required this.lineIndex,
    required this.mobile,
    required this.onSave,
    required this.onCancelResource,
  });
  final TextEditingController editor;
  final LineNumberIndex lineIndex;
  final bool mobile;
  final VoidCallback onSave, onCancelResource;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<MarkerColors>()!;
    final writing = ref.watch(
      workflowPreferencesProvider.select((s) => s.writing),
    );
    final insets = mobile
        ? MobileCutoutArea.controlsOf(context)
        : EdgeInsets.zero;
    return DefaultTextStyle(
      style: TextStyle(
        fontSize: 11,
        fontFamily: MarkerFonts.ui,
        fontFamilyFallback: MarkerFonts.fallback,
        color: c.textTertiary,
      ),
      child: Container(
        key: const Key('document-status-bar'),
        height: 24,
        color: c.bgToolbar,
        padding: EdgeInsets.fromLTRB(
          16 + (writing ? insets.left : 0),
          0,
          16 + insets.right,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: _CursorPosition(editor: editor, index: lineIndex),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 3,
              child: _DocumentSaveStatus(editor: editor, onSave: onSave),
            ),
            Expanded(
              flex: 5,
              child: _DocumentStatistics(editor: editor, index: lineIndex),
            ),
            _StopResourceAction(onPressed: onCancelResource),
          ],
        ),
      ),
    );
  }
}

class _CursorPosition extends StatelessWidget {
  const _CursorPosition({required this.editor, required this.index});
  final TextEditingController editor;
  final LineNumberIndex index;
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: editor,
        builder: (context, value, _) {
          index.update(value.text);
          final offset = value.selection.isValid
              ? value.selection.extentOffset
              : 0;
          final line = index.lineAt(offset);
          return Text(
            AppLocalizations.of(context).message(AppMessage.lnValueColValue, {
              'p0': line + 1,
              'p1': offset - index.start(line) + 1,
            }),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11),
          );
        },
      );
}

class _DocumentSaveStatus extends ConsumerWidget {
  const _DocumentSaveStatus({required this.editor, required this.onSave});
  final TextEditingController editor;
  final VoidCallback onSave;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(workspaceProvider.select((s) => s.activeId));
    final status = ref.watch(autosaveProvider.select((s) => s[id]));
    final document = ref.watch(
      editorProvider.select(
        (s) => (path: s.path, saved: s.saved, busy: s.busy),
      ),
    );
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: editor,
      builder: (context, value, _) {
        final dirty = value.text != document.saved;
        final message = document.path == null
            ? AppMessage.draftNotSavedToFile
            : switch (status) {
                SaveStatus.saving => AppMessage.saving,
                SaveStatus.failed => AppMessage.saveFailedRetry,
                SaveStatus.conflict => AppMessage.fileChangedResolve,
                SaveStatus.deleted => AppMessage.fileDeleted,
                _ => dirty ? AppMessage.pendingSave : AppMessage.saved,
              };
        return MarkerSaveStatus(
          key: const Key('save-status'),
          label: l10n.message(message),
          status:
              status ??
              (document.path == null
                  ? null
                  : dirty
                  ? SaveStatus.pending
                  : SaveStatus.saved),
          onPressed: document.busy ? null : onSave,
        );
      },
    );
  }
}

class _DocumentStatistics extends ConsumerWidget {
  const _DocumentStatistics({required this.editor, required this.index});
  final TextEditingController editor;
  final LineNumberIndex index;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final work = ref.watch(
      resourceUiProvider.select(
        (s) => (
          busy: s.busy,
          operation: s.operation,
          done: s.done,
          total: s.total,
        ),
      ),
    );
    final exporting = ref.watch(
      exportControllerProvider.select((s) => s.isLoading),
    );
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: editor,
      builder: (context, value, _) {
        index.update(value.text);
        return Text(
          work.busy
              ? '${work.operation}${work.total > 0 ? ' ${work.done}/${work.total}' : ''}'
              : exporting
              ? l10n.exportingDocument
              : '${index.characters} ${l10n.message(AppMessage.characters)} · UTF-8 · Markdown',
          key: const Key('document-statistics'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 11),
        );
      },
    );
  }
}

class _StopResourceAction extends ConsumerWidget {
  const _StopResourceAction({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(resourceUiProvider.select((s) => s.busy));
    if (!busy) return const SizedBox.shrink();
    return CupertinoButton(
      key: const Key('stop-resource-operation'),
      padding: const EdgeInsets.only(left: 8),
      minimumSize: const Size(0, 20),
      onPressed: onPressed,
      child: Text(
        AppLocalizations.of(context).stop,
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}
