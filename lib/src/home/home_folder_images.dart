part of '../../main.dart';

extension _HomeFolderImages on _MarkerHomeState {
  ResourceItem _workspaceImage(String path) => ResourceItem(
    File(path).absolute.uri.toString(),
    p.basename(path),
    ResourceAvailability.local,
    path: path,
  );

  Future<void> _openWorkspaceEntry(String path) async {
    if (!isWorkspaceImage(path)) {
      await _openPath(path);
      return;
    }
    final item = _workspaceImage(path);
    await _previewResourceImage(
      item,
      showLocate: false,
      onMore: (position) => _workspaceImageMenu(path, position: position),
    );
  }

  Future<void> _workspaceImageMenu(String path, {Offset? position}) async {
    final entries = <(String, String, IconData)>[
      ('preview', _l10n.message(AppMessage.viewImage), CupertinoIcons.photo),
      if (!_isMobile)
        (
          'reveal',
          _l10n.message(AppMessage.showInFileManager),
          CupertinoIcons.folder,
        ),
    ];
    final action = position == null
        ? await _resourceChoice(p.basename(path), entries)
        : await showMarkerContextMenu(
            context: context,
            position: position,
            entries: entries,
          );
    if (action == null || !mounted) return;
    if (action == 'preview') {
      await _action(() => _openWorkspaceEntry(path));
    } else if (action == 'reveal') {
      await _action(() => ref.read(resourcePlatformProvider).reveal(path));
    }
  }
}
