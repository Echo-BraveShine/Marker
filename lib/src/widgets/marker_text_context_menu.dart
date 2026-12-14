import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';
import 'marker_floating_surface.dart';
import 'marker_hover_surface.dart';

/// The editor and selectable preview share a single selection-menu surface.
Widget markerTextContextMenu(BuildContext context, EditableTextState state) {
  return _menu(
    context,
    state.contextMenuButtonItems,
    state.contextMenuAnchors,
    state.hideToolbar,
  );
}

Widget markerPreviewContextMenu(
  BuildContext context,
  SelectableRegionState state,
) => _menu(
  context,
  state.contextMenuButtonItems,
  state.contextMenuAnchors,
  state.hideToolbar,
);

Widget _menu(
  BuildContext context,
  List<ContextMenuButtonItem> items,
  TextSelectionToolbarAnchors anchors,
  VoidCallback hide,
) {
  final colors = Theme.of(context).extension<MarkerColors>()!;
  return LayoutBuilder(
    builder: (context, constraints) {
      final mobile =
          Theme.of(context).platform == TargetPlatform.iOS ||
          Theme.of(context).platform == TargetPlatform.android;
      final rowHeight = mobile ? 44.0 : 34.0;
      final safe = MediaQuery.paddingOf(context);
      final width = math.min(
        240.0,
        math.max(1.0, constraints.maxWidth - safe.horizontal - 16),
      );
      final height = math.min(
        items.length * rowHeight + 12,
        math.max(1.0, constraints.maxHeight - safe.vertical - 16),
      );
      final x = anchors.primaryAnchor.dx.clamp(
        safe.left + 8,
        math.max(safe.left + 8, constraints.maxWidth - safe.right - width - 8),
      );
      final y = anchors.primaryAnchor.dy.clamp(
        safe.top + 8,
        math.max(
          safe.top + 8,
          constraints.maxHeight - safe.bottom - height - 8,
        ),
      );
      return Stack(
        children: [
          Positioned(
            left: x.toDouble(),
            top: y.toDouble(),
            width: width,
            child: Focus(
              autofocus: false,
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.escape) {
                  hide();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: MarkerFloatingSurface(
                key: const Key('marker-text-context-menu'),
                width: width,
                padding: const EdgeInsets.all(6),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.max(0.0, height - 12),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in items)
                          SizedBox(
                            height: rowHeight,
                            child: MarkerHoverSurface(
                              onTap: item.onPressed,
                              child: CupertinoButton(
                                minimumSize: Size.zero,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                onPressed: item.onPressed,
                                child: Row(
                                  children: [
                                    Icon(
                                      switch (item.type) {
                                        ContextMenuButtonType.cut =>
                                          CupertinoIcons.scissors,
                                        ContextMenuButtonType.copy =>
                                          CupertinoIcons.doc_on_doc,
                                        ContextMenuButtonType.paste =>
                                          CupertinoIcons.doc_on_clipboard,
                                        ContextMenuButtonType.selectAll =>
                                          CupertinoIcons.selection_pin_in_out,
                                        _ => CupertinoIcons.ellipsis,
                                      },
                                      size: 16,
                                      color: colors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.label ??
                                            CupertinoTextSelectionToolbarButton.getButtonLabel(
                                              context,
                                              item,
                                            ),
                                        style: MarkerStyle.body.copyWith(
                                          color: colors.textPrimary,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ],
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
          ),
        ],
      );
    },
  );
}
