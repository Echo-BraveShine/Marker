import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import '../l10n/app_localizations.dart';
import '../resources/resource_service.dart';
import '../theme/marker_colors.dart';
import '../widgets/marker_dialog.dart';
import 'workspace_plan.dart';

typedef WorkspaceReviewChoice = ({String action, WorkspaceIssue? issue});

class WorkspaceReviewPanel extends StatelessWidget {
  const WorkspaceReviewPanel({
    super.key,
    required this.plan,
    this.forImport = false,
    this.canAuthorize = false,
  });
  final WorkspacePlan plan;
  final bool forImport, canAuthorize;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    void choose(String action, [WorkspaceIssue? issue]) =>
        Navigator.pop(context, (action: action, issue: issue));
    return MarkerDialog(
      key: const Key('workspace-review-panel'),
      width: 580,
      title: Text(l10n.message(AppMessage.createDocumentWorkspace)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (forImport)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l10n.message(AppMessage.workspaceImportHint)),
            ),
          Text(
            plan.source,
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Icon(CupertinoIcons.arrow_down, size: 14),
          ),
          Text(
            plan.target,
            key: const Key('workspace-target-path'),
            style: TextStyle(fontSize: 12, color: colors.textPrimary),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.message(AppMessage.workspaceResourceSummary, {
              'p0': plan.files.length,
              'p1': plan.duplicates,
            }),
          ),
          if (plan.issues.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l10n.message(AppMessage.workspaceIssuesBlocking)),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: ListView.builder(
                itemCount: plan.issues.length,
                itemBuilder: (context, index) {
                  final issue = plan.issues[index];
                  final error = issue.error;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          issue.path,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          error is ResourceFailure
                              ? error.localize(
                                  Localizations.localeOf(
                                    context,
                                  ).toLanguageTag(),
                                )
                              : l10n.message(
                                  AppMessage.fileOperationFailedValue,
                                  {'p0': error},
                                ),
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.textSecondary,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (issue.canLocate)
                              CupertinoButton(
                                key: ValueKey('workspace-locate-$index'),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                minimumSize: const Size(44, 32),
                                onPressed: () => choose('locate', issue),
                                child: Text(
                                  l10n.message(AppMessage.locateResource),
                                ),
                              ),
                            if (canAuthorize && issue.denied)
                              CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                minimumSize: const Size(44, 32),
                                onPressed: () => choose('authorize', issue),
                                child: Text(
                                  l10n.message(AppMessage.allowFolderAccess2),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
      actions: [
        MarkerDialogButton(
          primary: true,
          onPressed: () => choose(plan.issues.isEmpty ? 'create' : 'retry'),
          child: Text(
            l10n.message(
              plan.issues.isEmpty
                  ? AppMessage.createDocumentWorkspace
                  : AppMessage.retry,
            ),
          ),
        ),
      ],
    );
  }
}
