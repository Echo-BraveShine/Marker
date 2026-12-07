import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip;
import '../providers/autosave_provider.dart';
import '../theme/marker_colors.dart';

class MarkerSaveStatus extends StatelessWidget {
  const MarkerSaveStatus({
    super.key,
    required this.label,
    required this.status,
    required this.onPressed,
  });
  final String label;
  final SaveStatus? status;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    final warning =
        status == SaveStatus.failed ||
        status == SaveStatus.conflict ||
        status == SaveStatus.deleted;
    final color = warning
        ? CupertinoColors.systemRed.resolveFrom(context)
        : colors.textSecondary;
    return Semantics(
      liveRegion: warning,
      child: Tooltip(
        message: label,
        child: CupertinoButton(
          minimumSize: Size.zero,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == SaveStatus.saving)
                Icon(CupertinoIcons.arrow_2_circlepath, size: 12, color: color)
              else
                Icon(
                  warning
                      ? CupertinoIcons.exclamationmark_circle
                      : status == null
                      ? CupertinoIcons.doc_text
                      : status == SaveStatus.pending
                      ? CupertinoIcons.clock
                      : CupertinoIcons.checkmark_circle,
                  size: 12,
                  color: color,
                ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
