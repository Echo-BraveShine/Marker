import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';

/// A compact, stable empty/error/loading state inside an existing content pane.
class MarkerPanelState extends StatelessWidget {
  const MarkerPanelState({
    super.key,
    required this.label,
    this.icon = CupertinoIcons.doc_text,
    this.loading = false,
    this.actionLabel,
    this.actionKey,
    this.onAction,
  });
  final String label;
  final IconData icon;
  final bool loading;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 28,
                child: loading
                    ? const CupertinoActivityIndicator()
                    : Icon(icon, size: 24, color: colors.textSecondary),
              ),
              if (label.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: MarkerStyle.body.copyWith(
                    fontSize: 12,
                    color: colors.textSecondary,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
              if (actionLabel != null && onAction != null)
                CupertinoButton(
                  key: actionKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  minimumSize: const Size(44, 36),
                  onPressed: onAction,
                  child: Text(
                    actionLabel!,
                    style: MarkerStyle.body.copyWith(color: colors.textAccent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
