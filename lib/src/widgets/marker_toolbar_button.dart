import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show Theme, Tooltip, RoundedRectangleBorder;
import '../theme/marker_colors.dart';
import 'marker_hover_surface.dart';
import '../theme/marker_fonts.dart';
import '../theme/marker_style.dart';

/// Full-height hit area with compact Apple-style visual chrome.
class MarkerToolbarButton extends StatelessWidget {
  const MarkerToolbarButton({
    super.key,
    required this.label,
    required this.child,
    required this.onPressed,
    this.selected = false,
    this.width = MarkerStyle.toolbarButtonWidth,
  });

  final String label;
  final Widget child;
  final VoidCallback? onPressed;
  final bool selected;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return Semantics(
      label: label,
      button: true,
      enabled: onPressed != null,
      onTap: onPressed,
      excludeSemantics: true,
      selected: selected,
      child: Tooltip(
        message: label,
        child: SizedBox(
          width: width,
          height: MarkerStyle.toolbarHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              var visualWidth = MarkerStyle.toolbarVisualSize;
              if (child is Text) {
                final text = child as Text;
                final measure = TextPainter(
                  text: TextSpan(
                    text: text.data,
                    children: text.textSpan == null ? null : [text.textSpan!],
                    style: MarkerStyle.body
                        .copyWith(
                          fontFamily: MarkerFonts.ui,
                          fontFamilyFallback: MarkerFonts.fallback,
                        )
                        .merge(text.style),
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 1,
                )..layout();
                visualWidth = measure.width + 12;
                measure.dispose();
              }
              visualWidth = visualWidth.clamp(
                MarkerStyle.toolbarVisualSize,
                constraints.maxWidth < MarkerStyle.toolbarVisualSize
                    ? MarkerStyle.toolbarVisualSize
                    : constraints.maxWidth,
              );
              return MarkerHoverSurface(
                customBorder: _ToolbarHoverBorder(visualWidth),
                onTap: onPressed,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  focusColor: colors.textAccent.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(
                    MarkerStyle.controlRadius,
                  ),
                  onPressed: onPressed,
                  child: Opacity(
                    opacity: onPressed == null ? .38 : 1,
                    child: Center(
                      child: SizedBox(
                        width: visualWidth,
                        height: MarkerStyle.toolbarVisualSize,
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected ? colors.bgSelected : null,
                            borderRadius: BorderRadius.circular(
                              MarkerStyle.controlRadius,
                            ),
                          ),
                          child: IconTheme(
                            data: IconThemeData(
                              size: MarkerStyle.toolbarIconSize,
                              color: selected
                                  ? colors.textAccent
                                  : colors.textSecondary,
                            ),
                            child: DefaultTextStyle(
                              style: MarkerStyle.body.copyWith(
                                fontFamily: MarkerFonts.ui,
                                fontFamilyFallback: MarkerFonts.fallback,
                                color: selected
                                    ? colors.textAccent
                                    : colors.textSecondary,
                                decoration: TextDecoration.none,
                              ),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Paint hover in the visual bounds while hit testing the full toolbar slot.
class _ToolbarHoverBorder extends RoundedRectangleBorder {
  _ToolbarHoverBorder(this.width)
    : super(borderRadius: BorderRadius.circular(MarkerStyle.controlRadius));
  final double width;
  @override
  bool operator ==(Object other) =>
      other is _ToolbarHoverBorder && other.width == width;
  @override
  int get hashCode => Object.hash(runtimeType, width);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      super.getOuterPath(
        Rect.fromCenter(
          center: rect.center,
          width: width.clamp(0, rect.width),
          height: MarkerStyle.toolbarVisualSize.clamp(0, rect.height),
        ),
        textDirection: textDirection,
      );
}
