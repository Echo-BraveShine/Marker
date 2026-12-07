import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart';
import '../l10n/message_catalog.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_fonts.dart';
import 'marker_floating_surface.dart';
import 'marker_hover_surface.dart';
import 'package:flutter/foundation.dart';

/// A menu anchored in root-overlay coordinates, including scaled mobile views.
Future<String?> showMarkerContextMenu({
  required BuildContext context,
  required Offset position,
  required List<(String, String, IconData)> entries,
}) {
  final overlay = Overlay.of(
    context,
    rootOverlay: true,
  ).context.findRenderObject();
  final anchor = overlay is RenderBox
      ? overlay.globalToLocal(position)
      : position;
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: messageForLanguage(
      Localizations.localeOf(context).toLanguageTag(),
      AppMessage.dismissPanel,
    ),
    barrierColor: CupertinoColors.black.withValues(alpha: 0),
    transitionDuration: const Duration(milliseconds: 100),
    pageBuilder: (context, animation, secondary) => LayoutBuilder(
      builder: (context, constraints) {
        final colors = Theme.of(context).extension<MarkerColors>()!;
        final safe = MediaQuery.viewPaddingOf(context);
        final left = math.max(8.0, safe.left),
            right = math.max(8.0, safe.right);
        final top = math.max(8.0, safe.top);
        final bottom = math.max(
          8.0,
          math.max(safe.bottom, MediaQuery.viewInsetsOf(context).bottom),
        );
        final width = math.min(
          240.0,
          math.max(1.0, constraints.maxWidth - left - right),
        );
        final available = math.max(1.0, constraints.maxHeight - top - bottom);
        final mobile =
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android;
        final rowHeight = mobile ? 44.0 : 34.0;
        final separators = entries
            .where((e) => e.$1 == 'delete' && entries.indexOf(e) > 0)
            .length;
        final height = math.min(
          available,
          entries.length * rowHeight + 12 + separators * 9,
        );
        final x = anchor.dx.clamp(
          left,
          math.max(left, constraints.maxWidth - right - width),
        );
        final y = (anchor.dy + 4).clamp(
          top,
          math.max(top, constraints.maxHeight - bottom - height),
        );
        return Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.escape) {
              Navigator.pop(context);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Stack(
            children: [
              Positioned(
                left: x.toDouble(),
                top: y.toDouble(),
                width: width,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: available),
                  child: MarkerFloatingSurface(
                    key: const Key('anchored-context-menu'),
                    width: width,
                    padding: const EdgeInsets.all(6),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final entry in entries) ...[
                            if (entry.$1 == 'delete' &&
                                entries.indexOf(entry) > 0)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Container(
                                  height: 1,
                                  color: colors.separatorSoft,
                                ),
                              ),
                            SizedBox(
                              height: rowHeight,
                              child: MarkerHoverSurface(
                                onTap: () => Navigator.pop(context, entry.$1),
                                child: CupertinoButton(
                                  key: ValueKey(
                                    'context-menu-entry-${entry.$1}',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  alignment: Alignment.centerLeft,
                                  onPressed: () =>
                                      Navigator.pop(context, entry.$1),
                                  child: Row(
                                    children: [
                                      Icon(
                                        entry.$3,
                                        size: 16,
                                        color: entry.$1 == 'delete'
                                            ? CupertinoColors.systemRed
                                            : colors.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          entry.$2,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: MarkerFonts.ui,
                                            fontFamilyFallback:
                                                MarkerFonts.fallback,
                                            fontSize: 13,
                                            height: 1.2,
                                            decoration: TextDecoration.none,
                                            color: entry.$1 == 'delete'
                                                ? CupertinoColors.systemRed
                                                : colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
