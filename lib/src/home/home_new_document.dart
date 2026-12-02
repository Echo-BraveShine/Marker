part of '../../main.dart';

extension _HomeNewDocument on _MarkerHomeState {
  Future<void> _newFile() async {
    // The global action never inherits a hidden sidebar directory selection.
    String? directory;
    String name = 'Untitled.md';
    if (_isMobile) {
      final candidate = await MobileDocumentStore().newDocumentPath();
      directory = p.dirname(candidate);
      name = p.basename(candidate);
    } else {
      directory = await _chooseNewDocumentDirectory(
        _path == null ? null : p.dirname(_path!),
      );
    }
    if (directory == null || !mounted) return;
    final created = await _createNewDocument(directory, name: name);
    if (created && mounted) _showDocumentList();
  }

  Future<String?> _chooseNewDocumentDirectory(String? current) async {
    if (desktopWindow && defaultTargetPlatform == TargetPlatform.macOS) {
      return ref
          .read(resourcePlatformProvider)
          .authorizeDirectory(
            current ?? (await getApplicationDocumentsDirectory()).path,
            languageTag: _languageTag,
            forWorkspace: true,
          );
    }
    return getDirectoryPath(initialDirectory: current);
  }

  Future<bool> _createNewDocument(
    String directory, {
    required String name,
    bool fixedDirectory = false,
  }) async {
    final service = NewDocumentService();
    final created = await showMarkerDialog<String>(
      context: context,
      builder: (_) => NewDocumentPanel(
        directory: directory,
        name: name,
        chooseDirectory: _isMobile || fixedDirectory
            ? null
            : (current) => _chooseNewDocumentDirectory(current),
        create: (parent, input, matchingFolder) async {
          if (fixedDirectory) {
            final root = ref.read(folderRootProvider).asData?.value;
            if (root == null) {
              throw const ResourceFailure.localized(
                AppMessage.folderInvalidDestination,
              );
            }
            await FolderOperations(root).checkedDirectory(parent);
          }
          return _withResourceAccess(
            () => service.create(parent, input, matchingFolder: matchingFolder),
            directory: parent,
          );
        },
      ),
    );
    if (created == null || !mounted) return false;
    ref.invalidate(folderEntriesProvider);
    ref.read(folderTreeRevisionProvider.notifier).refresh();
    await _openPath(created);
    if (mounted && !_isMobile) _focus.requestFocus();
    return true;
  }
}
