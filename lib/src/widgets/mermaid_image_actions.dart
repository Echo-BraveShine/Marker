import 'package:file_picker/file_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../export/export_destination.dart';
import '../l10n/app_localizations.dart';
import 'marker_context_menu.dart';
import 'marker_dialog.dart';

/// Save the already-rendered image; never rerender or capture a scaled widget.
final mermaidImageSaveProvider = Provider<Future<void> Function(Uint8List)>((
  ref,
) {
  return (bytes) async {
    final mobile =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    if (mobile) {
      await FilePicker.saveFile(
        fileName: 'mermaid.png',
        bytes: bytes,
        mimeType: 'image/png',
      );
      return;
    }
    final target = await getSaveLocation(
      suggestedName: 'mermaid.png',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'PNG', extensions: ['png']),
      ],
    );
    if (target == null) return;
    await ExportDestinationWriter().write(
      bytes,
      selectedPath: target.path,
      extension: 'png',
    );
  };
});

class MermaidImageActions extends ConsumerStatefulWidget {
  const MermaidImageActions({
    super.key,
    required this.bytes,
    required this.child,
  });
  final Uint8List bytes;
  final Widget child;
  @override
  ConsumerState<MermaidImageActions> createState() =>
      _MermaidImageActionsState();
}

class _MermaidImageActionsState extends ConsumerState<MermaidImageActions> {
  bool _active = false;
  Future<void> _menu(Offset position) async {
    if (_active) return;
    _active = true;
    final bytes = widget.bytes;
    final l10n = AppLocalizations.of(context);
    try {
      final selected = await showMarkerContextMenu(
        context: context,
        position: position,
        entries: [
          ('save', '${l10n.save} PNG', CupertinoIcons.square_arrow_down),
        ],
      );
      if (!mounted || selected != 'save') return;
      await ref.read(mermaidImageSaveProvider)(bytes);
    } catch (error) {
      if (!mounted) return;
      await showMarkerDialog<void>(
        context: context,
        builder: (_) => MarkerDialog(
          title: Text(l10n.fileOperationFailed),
          content: Text(
            l10n.message(AppMessage.fileOperationFailedValue, {'p0': error}),
          ),
        ),
      );
    } finally {
      _active = false;
    }
  }

  void _preview() {
    final l10n = AppLocalizations.of(context);
    showMarkerDialog<void>(
      context: context,
      builder: (_) => MarkerDialog(
        title: Text('Mermaid · ${l10n.preview}'),
        width: 1100,
        height: MediaQuery.sizeOf(context).height * .85,
        contentPadding: const EdgeInsets.all(12),
        scrollable: false,
        content: ClipRect(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 16,
            child: Center(
              child: Image.memory(widget.bytes, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _preview,
      onSecondaryTapUp: (details) => _menu(details.globalPosition),
      onLongPressStart: (details) => _menu(details.globalPosition),
      child: widget.child,
    ),
  );
}
