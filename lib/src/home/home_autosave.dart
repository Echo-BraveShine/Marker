part of '../../main.dart';

extension _HomeAutosave on _MarkerHomeState {
  Future<void> _flushAutosave({bool force = false}) async {
    if (!mounted || _restoring || ref.read(resourceUiProvider).busy) return;
    _snapshot();
    await ref.read(autosaveProvider.notifier).flush(force: force);
    if (mounted) await _syncDeletedDocuments(duringSave: true);
  }

  void _handleAutosaveLifecycle(AppLifecycleState state) {
    if (!mounted || _restoring) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncDeletedDocuments());
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(
        _flushAutosave(force: true)
            .then((_) async {
              if (mounted) await _persist();
            })
            .catchError((Object error) {
              if (mounted) _error(error);
            }),
      );
    }
  }

  Future<bool> _resolveSaveConflict(String id) async {
    _focus.unfocus();
    final doc = _workspace.active;
    if (doc == null || doc.id != id || doc.path == null) return false;
    final disk = await File(doc.path!).readAsString();
    if (!mounted || _workspace.active?.id != id) return false;
    final choice = await _compareDiskVersions(_controller.text, disk);
    if (!mounted || _workspace.active?.id != id) return false;
    if (choice == 'copy') return _save(as: true);
    if (choice == 'mine') {
      final ok = await ref
          .read(autosaveProvider.notifier)
          .saveDocument(id, overwrite: true, expectedDisk: disk);
      if (ok) await _persist();
      return ok;
    }
    if (choice == 'load' && _path != null) {
      final text = await File(_path!).readAsString();
      _workspace.snapshot(text, text, _path);
      ref.read(autosaveProvider.notifier).retry(id);
      _loadActive();
      await _persist();
      return true;
    }
    return false;
  }
}
