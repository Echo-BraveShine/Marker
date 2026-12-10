part of '../../main.dart';

extension _HomeFileActions on _MarkerHomeState {
  Future<void> _action(Future<void> Function() action) async {
    if (_busy || _restoring) return;
    _update(() => _busy = true);
    try {
      await ref.read(autosaveProvider.notifier).waitForIdle();
      if (!mounted) return;
      await action();
    } on ResourceCancelled {
      if (mounted) _toast(_l10n.message(AppMessage.remainingWorkStopped));
    } catch (e, stack) {
      if (kDebugMode) debugPrint('Document action failed: $e\n$stack');
      _error(e);
    } finally {
      if (mounted) {
        _update(() => _busy = false);
        if (_closeRequested && desktopWindow) {
          _closeRequested = false;
          scheduleMicrotask(onWindowClose);
        } else {
          _drainExternalFiles();
        }
      }
    }
  }

  Future<void> _open() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Markdown',
          extensions: ['md', 'markdown', 'txt', if (_isMobile) 'zip'],
          uniformTypeIdentifiers: const [
            'public.text',
            'net.daringfireball.markdown',
            'public.zip-archive',
          ],
        ),
      ],
    );
    if (file == null) return;
    if (_isMobile) {
      await _importMobileFile(file);
    } else {
      await _openPath(file.path);
    }
  }

  Future<void> _openPath(String input) async {
    await ref
        .read(documentLifecycleProvider)
        .open(
          input,
          snapshot: _snapshot,
          loadActive: _loadActive,
          persist: _persist,
          canContinue: () => mounted,
        );
  }
}
