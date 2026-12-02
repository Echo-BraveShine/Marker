import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../l10n/app_localizations.dart';
import '../theme/marker_colors.dart';
import 'folder_provider.dart';

class FolderSidebar extends ConsumerWidget {
  const FolderSidebar({
    super.key,
    required this.onOpen,
    this.activePath,
    this.onManage,
    this.mobile = false,
    this.onBack,
  });
  final bool mobile;
  final VoidCallback? onBack;
  final ValueChanged<String> onOpen;
  final String? activePath;
  final void Function(String path, bool directory, Offset position)? onManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final root = ref.watch(folderRootProvider).asData?.value;
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Row(
          children: [
            if (onBack != null)
              CupertinoButton(
                key: const Key('sidebar-open-documents-tab'),
                padding: const EdgeInsets.all(8),
                minimumSize: const Size(36, 36),
                onPressed: onBack,
                child: Icon(
                  CupertinoIcons.chevron_left,
                  size: 14,
                  semanticLabel: l10n.documents,
                ),
              ),
            Expanded(
              child: Tooltip(
                message: root ?? '',
                child: CupertinoButton(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  onPressed: root == null
                      ? null
                      : () => ref
                            .read(folderTargetProvider.notifier)
                            .select(root),
                  child: Text(
                    root == null
                        ? l10n.message(AppMessage.openFolderWorkspace)
                        : p.basename(root),
                    key: const Key('workspace-root-name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: ref.watch(folderTargetProvider) == root
                          ? Theme.of(
                              context,
                            ).extension<MarkerColors>()!.textAccent
                          : Theme.of(
                              context,
                            ).extension<MarkerColors>()!.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            if (root != null && onManage != null)
              Builder(
                builder: (anchor) => CupertinoButton(
                  key: const Key('workspace-root-menu'),
                  padding: const EdgeInsets.all(8),
                  minimumSize: const Size(36, 36),
                  onPressed: () {
                    final box = anchor.findRenderObject() as RenderBox;
                    onManage!(
                      root,
                      true,
                      box.localToGlobal(Offset(0, box.size.height)),
                    );
                  },
                  child: const Icon(CupertinoIcons.ellipsis, size: 16),
                ),
              ),
          ],
        ),
        if (root != null)
          Expanded(
            child: SingleChildScrollView(
              key: PageStorageKey('workspace-scroll:$root'),
              child: _DirectoryRows(
                key: ValueKey((root, ref.watch(folderTreeRevisionProvider))),
                path: root,
                depth: 0,
                onOpen: onOpen,
                activePath: activePath,
                onManage: onManage,
              ),
            ),
          ),
      ],
    );
  }
}

class _DirectoryRows extends ConsumerStatefulWidget {
  const _DirectoryRows({
    super.key,
    required this.path,
    required this.depth,
    required this.onOpen,
    this.activePath,
    this.onManage,
  });
  final String path;
  final int depth;
  final ValueChanged<String> onOpen;
  final String? activePath;
  final void Function(String path, bool directory, Offset position)? onManage;
  @override
  ConsumerState<_DirectoryRows> createState() => _DirectoryRowsState();
}

class _DirectoryRowsState extends ConsumerState<_DirectoryRows> {
  final Set<String> expanded = {};
  @override
  void initState() {
    super.initState();
    _restoreExpansion();
  }

  @override
  void didUpdateWidget(covariant _DirectoryRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePath != widget.activePath) _revealActive();
  }

  void _revealActive() {
    final active = widget.activePath;
    if (active == null || !p.isWithin(widget.path, active)) return;
    final parts = p.split(p.relative(active, from: widget.path));
    if (parts.length > 1) {
      setState(() => expanded.add(p.join(widget.path, parts.first)));
    }
  }

  Future<void> _restoreExpansion() async {
    final prefs = await SharedPreferences.getInstance();
    final names = prefs.getStringList('folderExpanded:${widget.path}') ?? [];
    if (mounted) {
      setState(
        () => expanded.addAll(names.map((name) => p.join(widget.path, name))),
      );
      _revealActive();
    }
  }

  void _toggle(String path) {
    setState(
      () =>
          expanded.contains(path) ? expanded.remove(path) : expanded.add(path),
    );
    final names = expanded.map(p.basename).toList();
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setStringList('folderExpanded:${widget.path}', names),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return ref
        .watch(folderEntriesProvider(widget.path))
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: CupertinoActivityIndicator(),
          ),
          error: (_, _) => Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              AppLocalizations.of(context).message(
                AppMessage.theFileOrFolderIsMissingMovedOrNotDownloadedLocally,
              ),
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
          ),
          data: (entries) => Column(
            children: [
              for (final entry in entries) ...[
                GestureDetector(
                  onSecondaryTapUp: widget.onManage == null
                      ? null
                      : (details) => widget.onManage!(
                          entry.path,
                          entry is Directory,
                          details.globalPosition,
                        ),
                  onLongPressStart: widget.onManage == null
                      ? null
                      : (details) => widget.onManage!(
                          entry.path,
                          entry is Directory,
                          details.globalPosition,
                        ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: entry.path == widget.activePath
                          ? colors.bgSelected
                          : null,
                      border:
                          entry is Directory &&
                              ref.watch(folderTargetProvider) == entry.path
                          ? Border(
                              left: BorderSide(
                                color: colors.textAccent,
                                width: 2,
                              ),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoButton(
                            key: ValueKey('workspace-entry:${entry.path}'),
                            padding: EdgeInsets.fromLTRB(
                              8 + (widget.depth.clamp(0, 6) * 10).toDouble(),
                              9,
                              4,
                              9,
                            ),
                            minimumSize: const Size(0, 36),
                            onPressed: () {
                              ref
                                  .read(folderTargetProvider.notifier)
                                  .select(
                                    entry is Directory
                                        ? entry.path
                                        : p.dirname(entry.path),
                                  );
                              if (entry is Directory) {
                                _toggle(entry.path);
                              } else {
                                widget.onOpen(entry.path);
                              }
                            },
                            child: Row(
                              children: [
                                Icon(
                                  entry is Directory
                                      ? expanded.contains(entry.path)
                                            ? CupertinoIcons.folder_open
                                            : CupertinoIcons.folder
                                      : isWorkspaceImage(entry.path)
                                      ? CupertinoIcons.photo
                                      : CupertinoIcons.doc_text,
                                  size: 15,
                                  color: colors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    p.basename(entry.path),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.onManage != null)
                          Builder(
                            builder: (anchor) => CupertinoButton(
                              key: ValueKey('workspace-menu:${entry.path}'),
                              padding: const EdgeInsets.all(8),
                              minimumSize: const Size(36, 36),
                              onPressed: () {
                                final box =
                                    anchor.findRenderObject() as RenderBox;
                                widget.onManage!(
                                  entry.path,
                                  entry is Directory,
                                  box.localToGlobal(Offset(0, box.size.height)),
                                );
                              },
                              child: Icon(
                                CupertinoIcons.ellipsis,
                                size: 14,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (entry is Directory && expanded.contains(entry.path))
                  _DirectoryRows(
                    key: ValueKey(entry.path),
                    path: entry.path,
                    depth: widget.depth + 1,
                    onOpen: widget.onOpen,
                    activePath: widget.activePath,
                    onManage: widget.onManage,
                  ),
              ],
            ],
          ),
        );
  }
}
