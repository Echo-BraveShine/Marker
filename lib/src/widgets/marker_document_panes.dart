import 'package:flutter/widgets.dart';

/// Keep both pane elements mounted when their visible geometry changes.
/// Inactive panes retain selection, parser state and decoded image widgets.
class MarkerDocumentPanes extends StatelessWidget {
  const MarkerDocumentPanes({
    super.key,
    required this.mode,
    required this.ratio,
    required this.editor,
    required this.preview,
    required this.divider,
  });
  final int mode;
  final double ratio;
  final Widget editor, preview, divider;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final vertical = size.maxWidth < 560;
      final gap = vertical ? 1.0 : 8.0;
      final split = vertical
          ? (size.maxHeight - gap) / 2
          : (size.maxWidth - gap) * ratio;
      Widget pane({required bool editorPane, required Widget child}) {
        final hidden = editorPane ? mode == 2 : mode == 0;
        final full = editorPane ? mode == 0 : mode == 2;
        final start = editorPane || full ? 0.0 : split + gap;
        final length = full
            ? (vertical ? size.maxHeight : size.maxWidth)
            : editorPane
            ? split
            : (vertical ? size.maxHeight : size.maxWidth) - split - gap;
        return Positioned(
          left: vertical ? 0 : start,
          top: vertical ? start : 0,
          width: vertical ? size.maxWidth : length,
          height: vertical ? length : size.maxHeight,
          child: Offstage(
            offstage: hidden,
            child: TickerMode(
              enabled: !hidden,
              child: ExcludeFocus(excluding: hidden, child: child),
            ),
          ),
        );
      }

      return Stack(
        children: [
          pane(editorPane: true, child: editor),
          pane(editorPane: false, child: preview),
          if (mode == 1)
            Positioned(
              left: vertical ? 0 : split,
              top: vertical ? split : 0,
              width: vertical ? size.maxWidth : gap,
              height: vertical ? gap : size.maxHeight,
              child: divider,
            ),
        ],
      );
    },
  );
}
