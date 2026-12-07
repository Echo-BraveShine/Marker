import 'package:flutter/material.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';

/// Pointer feedback only; child controls retain focus, semantics and gestures.
class MarkerHoverSurface extends StatelessWidget {
  const MarkerHoverSurface({
    super.key,
    required this.child,
    this.onTap,
    this.customBorder,
  });
  final ShapeBorder? customBorder;
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        canRequestFocus: false,
        excludeFromSemantics: true,
        borderRadius: BorderRadius.circular(MarkerStyle.controlRadius),
        customBorder: customBorder,
        hoverColor: colors.bgHover,
        highlightColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: child,
      ),
    );
  }
}
