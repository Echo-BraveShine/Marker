part of '../../main.dart';

extension _HomeRestore on _MarkerHomeState {
  Future<void> _restore() async {
    try {
      await _documentSessions.ready;
      _sessionMobileRoot = await ref.read(mobileDocumentsRootProvider);
      if (!mounted) return;
      final restored = await _workspace.restore();
      if (!mounted) return;
      if (restored) await _upgradeWelcomeExamples();
      if (!mounted) return;
      if (!restored) {
        final draft = await _drafts.read();
        if (!mounted) return;
        if (draft != null && draft['text'] != draft['saved']) {
          final root = await ref.read(mobileDocumentsRootProvider);
          if (!mounted) return;
          final paths = MobilePathRestore(
            root,
            draft['mobileDocumentsRoot'] as String?,
          );
          final oldPath = draft['path'] as String?;
          final restoredPath = paths.restore(oldPath);
          final restoredText = await paths.images(
            draft['text'] as String,
            oldPath,
            restoredPath,
          );
          if (!mounted) return;
          _workspace.add(
            text: restoredText,
            saved: draft['saved'] as String,
            path: restoredPath,
          );
        } else {
          final store = ref.read(sampleDocumentStoreProvider);
          final path = await store?.initialize(defaultMarkdown);
          if (!mounted) return;
          if (path != null) {
            final text = await File(path).readAsString();
            if (!mounted) return;
            _workspace.add(text: text, saved: text, path: path);
          } else if (store == null) {
            _workspace.add(text: defaultMarkdown, saved: defaultMarkdown);
          }
        }
      }
      final store = ref.read(sampleDocumentStoreProvider);
      final legacy = _workspace.active;
      if (restored &&
          store != null &&
          legacy?.path == null &&
          (legacy?.text == defaultMarkdown ||
              SampleDocumentStore.isOlderBundledSample(legacy?.text ?? '')) &&
          legacy?.saved == legacy?.text) {
        final path = await store.initialize(defaultMarkdown);
        if (!mounted) return;
        if (path != null) {
          final text = await File(path).readAsString();
          if (!mounted) return;
          _workspace.snapshot(text, text, path);
        }
      }
      _documentSessions.retain(
        ref.read(workspaceProvider).documents.map((d) => d.id).toSet(),
      );
      _loadActive();
      await _workspace.persist();
      if (mounted &&
          ref.read(workspaceProvider).documents.any((d) => d.dirty)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _toast(_l10n.message(AppMessage.unsavedDraftsRestored));
        });
      }
    } catch (e) {
      _error(e);
    }
    if (mounted) {
      _restoring = false;
      _drainExternalFiles();
    }
  }
}
