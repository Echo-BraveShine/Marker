import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip, TooltipTriggerMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/editor_provider.dart';
import '../providers/workspace_provider.dart';
import '../theme/marker_colors.dart';
import 'marker_hover_surface.dart';

/// Document list owns selection/dirty subscriptions and row interaction layout.
/// Selection, command gating and menus remain delegated to the workbench.
class OpenedDocumentsList extends ConsumerWidget {
  const OpenedDocumentsList({
    super.key,
    required this.mobile,
    required this.expanded,
    required this.controller,
    required this.onSelect,
    required this.onActivate,
    required this.onMenu,
    required this.onError,
  });
  final bool mobile, expanded;
  final ScrollController controller;
  final Future<void> Function(String id) onSelect;
  final ValueChanged<String> onActivate;
  final void Function(OpenDocument document, Offset position) onMenu;
  final ValueChanged<Object> onError;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<MarkerColors>()!;
    final workspace = ref.watch(workspaceProvider);
    final enabled = ref.watch(
      editorProvider.select((s) => !s.busy && !s.restoring),
    );
    return ListView.builder(
      key: const PageStorageKey('opened-documents-scroll'),
      controller: controller,
      itemExtent: mobile ? 48 : 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: workspace.documents.length,
      itemBuilder: (context, index) {
        final document = workspace.documents[index];
        return GestureDetector(
          onLongPressStart: mobile && enabled
              ? (details) => onMenu(document, details.globalPosition)
              : null,
          onSecondaryTapUp: !enabled
              ? null
              : (details) => onMenu(document, details.globalPosition),
          child: Semantics(
            selected: document.id == workspace.activeId,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: MarkerHoverSurface(
                onTap: !enabled ? null : () => onActivate(document.id),
                child: Container(
                  height: mobile ? 44 : 32,
                  decoration: BoxDecoration(
                    color: document.id == workspace.activeId
                        ? c.bgSelected
                        : null,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          right: expanded ? (mobile ? 44 : 32) : 0,
                        ),
                        child: Tooltip(
                          triggerMode: mobile
                              ? TooltipTriggerMode.manual
                              : TooltipTriggerMode.longPress,
                          message: document.path ?? document.name,
                          child: CupertinoButton(
                            key: ValueKey('document-${document.id}'),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            onPressed: !enabled
                                ? null
                                : () async {
                                    try {
                                      await onSelect(document.id);
                                    } catch (error) {
                                      onError(error);
                                    }
                                  },
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.doc_text,
                                  size: 16,
                                  color: document.id == workspace.activeId
                                      ? c.textAccent
                                      : c.textSecondary,
                                ),
                                if (expanded) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${document.name}${document.dirty ? ' •' : ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight:
                                            document.id == workspace.activeId
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (expanded)
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          child: Builder(
                            builder: (anchor) => CupertinoButton(
                              key: ValueKey('document-more-${document.id}'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              minimumSize: Size(
                                mobile ? 44 : 32,
                                mobile ? 44 : 32,
                              ),
                              onPressed: !enabled
                                  ? null
                                  : () {
                                      final box =
                                          anchor.findRenderObject()
                                              as RenderBox;
                                      onMenu(
                                        document,
                                        box.localToGlobal(
                                          Offset(0, box.size.height),
                                        ),
                                      );
                                    },
                              child: Icon(
                                CupertinoIcons.ellipsis,
                                size: 18,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
