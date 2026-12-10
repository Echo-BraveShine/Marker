import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip, Ink;
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';
import 'marker_hover_surface.dart';

/// Quiet search-field affordance, aligned with the sidebar's document rows.
class MarkerDocumentSearchEntry extends StatelessWidget {
  const MarkerDocumentSearchEntry({
    super.key,
    required this.label,
    required this.onPressed,
    required this.shortcut,
    this.mobile = false,
  });
  final String label, shortcut;
  final VoidCallback? onPressed;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return Semantics(
      label: label,
      button: true,
      enabled: onPressed != null,
      onTap: onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: mobile ? label : '$label · $shortcut',
        child: Opacity(
          opacity: onPressed == null ? .45 : 1,
          child: MarkerHoverSurface(
            onTap: onPressed,
            child: CupertinoButton(
              minimumSize: Size(0, mobile ? 44 : MarkerStyle.toolbarVisualSize),
              padding: EdgeInsets.zero,
              borderRadius: BorderRadius.circular(MarkerStyle.controlRadius),
              focusColor: colors.textAccent.withValues(alpha: .12),
              onPressed: onPressed,
              child: Ink(
                key: const Key('document-search-surface'),
                height: MarkerStyle.toolbarVisualSize,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: colors.bgEditor,
                  borderRadius: BorderRadius.circular(
                    MarkerStyle.controlRadius,
                  ),
                  border: Border.all(color: colors.separatorSoft),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      Icon(
                        CupertinoIcons.doc_text_search,
                        size: 14,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MarkerStyle.body.copyWith(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      if (!mobile && constraints.maxWidth >= 170) ...[
                        const SizedBox(width: 8),
                        Text(
                          shortcut,
                          style: MarkerStyle.body.copyWith(
                            fontSize: 10,
                            color: colors.textTertiary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
