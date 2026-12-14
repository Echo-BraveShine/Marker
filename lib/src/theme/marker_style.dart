import 'package:flutter/widgets.dart';

/// Shared metrics for Marker workbench surfaces.
abstract final class MarkerStyle {
  // Text-field padding sits outside its scroll viewport; vertical padding
  // would leave fixed bands while preview content scrolls to the pane edges.
  static const documentPadding = EdgeInsets.symmetric(horizontal: 8);
  static const toolbarHeight = 44.0;
  static const syntaxButtonWidth = 32.0;
  static const mermaidPreviewMaxHeight = 480.0;
  static const mermaidPreviewMinHeight = 160.0;
  static const toolbarButtonWidth = 34.0;
  static const toolbarVisualSize = 28.0;
  static const toolbarIconSize = 16.0;
  static const toolbarDividerHeight = 16.0;
  static const space4 = 4.0;
  static const space8 = 8.0;
  static const space12 = 12.0;
  static const space16 = 16.0;
  static const space20 = 20.0;
  static const controlRadius = 7.0;
  static const groupRadius = 11.0;
  static const floatingRadius = 15.0;
  static const settingsRowHeight = 56.0;
  static const body = TextStyle(fontSize: 13, height: 1.38);
  static const heading = TextStyle(
    fontSize: 15,
    height: 1.3,
    letterSpacing: -.15,
    fontWeight: FontWeight.w600,
  );
}
