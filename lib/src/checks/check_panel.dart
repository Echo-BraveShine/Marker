import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_localizations.dart';
import '../providers/editor_provider.dart';
import '../providers/workspace_provider.dart';
import '../theme/marker_colors.dart';
import '../widgets/marker_dialog.dart';
import 'package:path/path.dart' as p;
import 'check_provider.dart';
import 'document_check.dart';

class DocumentCheckPanel extends ConsumerStatefulWidget {
  const DocumentCheckPanel({
    super.key,
    required this.request,
    required this.onRepair,
    this.workspace = false,
    this.canAuthorize = false,
  });
  final CheckRequest Function() request;
  final Future<bool> Function(CheckIssue issue) onRepair;
  final bool workspace, canAuthorize;
  @override
  ConsumerState<DocumentCheckPanel> createState() => _DocumentCheckPanelState();
}

class _DocumentCheckPanelState extends ConsumerState<DocumentCheckPanel> {
  bool _repairing = false;
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(documentCheckProvider.notifier).scan(widget.request());
      }
    });
  }

  Future<void> _repair(CheckIssue issue) async {
    setState(() => _repairing = true);
    try {
      if (await widget.onRepair(issue) && mounted) {
        await ref.read(documentCheckProvider.notifier).scan(widget.request());
      }
    } finally {
      if (mounted) {
        setState(() => _repairing = false);
        FocusScope.of(context).requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    final state = ref.watch(documentCheckProvider);
    // Reevaluate open-buffer freshness, without replacing editor state in build.
    ref.watch(editorProvider.select((s) => s.markdown));
    ref.watch(workspaceProvider);
    final request = widget.request();
    final current = [...request.documents, ...request.buffers];
    final report = state.report;
    final stale =
        report != null &&
        current.any(
          (d) => [...report.documents, ...report.buffers].any(
            (old) =>
                (old.key == d.key || old.path != null && old.path == d.path) &&
                (old.text != d.text || old.path != d.path),
          ),
        );
    final busy = state.busy || _repairing;
    final issues = report?.issues ?? const <CheckIssue>[];
    return PopScope(
      canPop: !_repairing,
      child: AbsorbPointer(
        absorbing: _repairing,
        child: MarkerDialog(
          key: const Key('document-check-panel'),
          width: 660,
          height: 520,
          scrollable: false,
          title: Text(
            l10n.message(
              widget.workspace
                  ? AppMessage.checkWorkspace
                  : AppMessage.checkDocument,
            ),
          ),
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          content: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (constraints.maxHeight > 220) ...[
                  Text(
                    l10n.message(AppMessage.checkSummaryHint),
                    style: TextStyle(fontSize: 12, color: colors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                ],
                if (state.busy)
                  Row(
                    children: [
                      const CupertinoActivityIndicator(),
                      const SizedBox(width: 8),
                      Text(l10n.message(AppMessage.checkInspecting)),
                    ],
                  )
                else
                  Text(
                    l10n.message(AppMessage.checkIssuesCount, {
                      'p0': issues.length,
                      'p1': report?.documents.length ?? 0,
                    }),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (stale)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.message(AppMessage.checkStale),
                      key: const Key('document-check-stale'),
                      style: TextStyle(color: colors.textAccent, fontSize: 12),
                    ),
                  ),
                if (state.failed) Text(l10n.message(AppMessage.checkFailed)),
                if (state.cancelled)
                  Text(l10n.message(AppMessage.remainingWorkStopped)),
                const SizedBox(height: 10),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.bgEditor,
                      border: Border.all(color: colors.separator),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: issues.isEmpty
                        ? Center(
                            child: Text(
                              state.busy
                                  ? '…'
                                  : l10n.message(
                                      state.failed
                                          ? AppMessage.checkFailed
                                          : state.cancelled
                                          ? AppMessage.remainingWorkStopped
                                          : report == null
                                          ? AppMessage.checkInspecting
                                          : AppMessage.checkNoIssues,
                                    ),
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            key: const Key('document-check-results'),
                            padding: const EdgeInsets.all(6),
                            itemCount: issues.length,
                            itemBuilder: (context, index) {
                              final issue = issues[index];
                              final severity = switch (issue.severity) {
                                CheckSeverity.error => AppMessage.checkError,
                                CheckSeverity.warning =>
                                  AppMessage.checkWarning,
                                CheckSeverity.uncertain =>
                                  AppMessage.checkUncertain,
                              };
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (index == 0 ||
                                      issues[index - 1].document.key !=
                                          issue.document.key)
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Text(
                                        widget.workspace &&
                                                request.root != null &&
                                                issue.document.path != null
                                            ? p.relative(
                                                issue.document.path!,
                                                from: request.root,
                                              )
                                            : issue.document.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: CupertinoButton(
                                          key: ValueKey(
                                            'document-check-issue-$index',
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          minimumSize: Size.zero,
                                          alignment: Alignment.centerLeft,
                                          onPressed: busy || stale
                                              ? null
                                              : () => Navigator.pop(
                                                  context,
                                                  issue,
                                                ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${l10n.message(severity)} · ${l10n.message(issue.message)}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: colors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${issue.line} · ${issue.value}',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: colors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if ((issue.repairable ||
                                              widget.canAuthorize &&
                                                  issue.accessDirectory !=
                                                      null) &&
                                          !stale)
                                        Tooltip(
                                          message: l10n.message(
                                            AppMessage.locateResource,
                                          ),
                                          child: CupertinoButton(
                                            key: ValueKey(
                                              'document-check-repair-$index',
                                            ),
                                            minimumSize: const Size(40, 40),
                                            padding: const EdgeInsets.all(8),
                                            onPressed: busy
                                                ? null
                                                : () => _repair(issue),
                                            child: Icon(
                                              CupertinoIcons.folder_open,
                                              size: 16,
                                              color: colors.textAccent,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (state.busy)
              MarkerDialogButton(
                onPressed: () =>
                    ref.read(documentCheckProvider.notifier).cancel(),
                child: Text(l10n.message(AppMessage.stop)),
              ),
            MarkerDialogButton(
              primary: true,
              onPressed: busy
                  ? null
                  : () => ref
                        .read(documentCheckProvider.notifier)
                        .scan(widget.request()),
              child: Text(l10n.message(AppMessage.checkAgain)),
            ),
          ],
        ),
      ),
    );
  }
}
