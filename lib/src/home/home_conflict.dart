part of '../../main.dart';

extension _HomeConflict on _MarkerHomeState {
  Widget _conflictNotice(MarkerColors colors) {
    final id = _workspace.active?.id;
    if (id == null ||
        !ref.watch(
          autosaveProvider.select((s) => s[id] == SaveStatus.conflict),
        )) {
      return const SizedBox.shrink();
    }
    return Container(
      key: const Key('external-conflict-notice'),
      color: colors.bgSelected,
      padding: EdgeInsets.only(
        left: 12,
        right: 8 + (_isMobile ? MobileCutoutArea.controlsOf(context).right : 0),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 16,
            color: colors.textAccent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _l10n.message(AppMessage.fileChangedOnDisk),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.textPrimary),
            ),
          ),
          CupertinoButton(
            key: const Key('resolve-external-conflict'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            minimumSize: const Size(44, 36),
            onPressed: _busy
                ? null
                : () => _action(() async {
                    await _resolveSaveConflict(id);
                  }),
            child: Text(
              _l10n.message(AppMessage.resolveConflict),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _compareDiskVersions(String local, String disk) {
    final colors = Theme.of(context).extension<MarkerColors>()!;
    final a = local.split('\n'), b = disk.split('\n');
    var prefix = 0, suffix = 0;
    while (prefix < a.length && prefix < b.length && a[prefix] == b[prefix]) {
      prefix++;
    }
    while (suffix < a.length - prefix &&
        suffix < b.length - prefix &&
        a[a.length - suffix - 1] == b[b.length - suffix - 1]) {
      suffix++;
    }
    Widget pane(String label, List<String> lines) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: colors.bgPreview,
                border: Border.all(color: colors.separatorSoft),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: SelectableText.rich(
                  TextSpan(
                    children: [
                      for (var i = 0; i < lines.length; i++)
                        TextSpan(
                          text: '${lines[i]}\n',
                          style: TextStyle(
                            backgroundColor:
                                i >= prefix && i < lines.length - suffix
                                ? colors.bgSelected
                                : null,
                          ),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textPrimary,
                    fontFamily: MarkerFonts.ui,
                    fontFamilyFallback: MarkerFonts.fallback,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return showMarkerDialog<String>(
      context: context,
      builder: (dialog) => MarkerDialog(
        width: 960,
        height: MediaQuery.sizeOf(context).height * .86,
        scrollable: false,
        title: Text(_l10n.message(AppMessage.compareVersions)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _l10n.message(
                AppMessage.autosavePausedYourEditsArePreservedAsADraft,
              ),
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  pane(_l10n.message(AppMessage.localVersion), a),
                  const SizedBox(width: 12),
                  pane(_l10n.message(AppMessage.diskVersion), b),
                ],
              ),
            ),
          ],
        ),
        actions: [
          MarkerDialogButton(
            onPressed: () => Navigator.pop(dialog, 'load'),
            child: Text(_l10n.message(AppMessage.loadDiskVersion)),
          ),
          MarkerDialogButton(
            onPressed: () => Navigator.pop(dialog, 'copy'),
            child: Text(_l10n.saveAs),
          ),
          MarkerDialogButton(
            onPressed: () => Navigator.pop(dialog, 'mine'),
            child: Text(_l10n.message(AppMessage.overwriteWithMyVersion)),
          ),
        ],
      ),
    );
  }
}
