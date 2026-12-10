part of '../../main.dart';

extension _HomeSave on _MarkerHomeState {
  Future<bool> _save({bool as = false}) async {
    if (as) await ref.read(autosaveProvider.notifier).flush(force: true);
    final activeId = _workspace.active?.id;
    await _syncDeletedDocuments(duringSave: true);
    if (!mounted || _workspace.active?.id != activeId) return false;
    var text = _controller.text;
    if (!as && _path != null && activeId != null) {
      await ref.read(autosaveProvider.notifier).flush(force: true);
      final status = ref.read(autosaveProvider)[activeId];
      if (status == SaveStatus.conflict) return _resolveSaveConflict(activeId);
      ref.read(autosaveProvider.notifier).retry(activeId);
      var saved = await ref
          .read(autosaveProvider.notifier)
          .saveDocument(activeId);
      if (!saved &&
          mounted &&
          ref.read(autosaveProvider)[activeId] == SaveStatus.conflict) {
        return _resolveSaveConflict(activeId);
      }
      final error = ref.read(autosaveProvider.notifier).errorFor(activeId);
      if (!saved &&
          mounted &&
          defaultTargetPlatform == TargetPlatform.macOS &&
          error is FileSystemException &&
          [1, 13].contains(error.osError?.errorCode)) {
        await _authorizeResourceFolder(p.dirname(_path!));
        saved = await ref
            .read(autosaveProvider.notifier)
            .saveDocument(activeId);
      }
      if (saved) {
        await _persist();
        return true;
      }
      if (!mounted) return false;
      final choice = await _resourceChoice(
        _l10n.message(AppMessage.saveFailed),
        [
          (
            'retry',
            _l10n.message(AppMessage.retry),
            CupertinoIcons.arrow_clockwise,
          ),
          ('copy', _l10n.saveAs, CupertinoIcons.doc_on_doc),
        ],
        description: _l10n.message(
          AppMessage.yourEditsAreKeptAsADraftCheckFolderAccessAndFreeSpace,
        ),
      );
      if (!mounted) return false;
      if (choice == 'copy') return _save(as: true);
      if (choice == 'retry') return _save();
      return false;
    }
    try {
      final sourcePath = _path;
      var path = sourcePath;
      if (as || path == null) {
        final target = await _chooseSaveLocation(suggestedName: _name);
        if (target == null) return false;
        path = target.path;
      }
      final targetPath = path;
      final duplicate = ref
          .read(workspaceProvider)
          .documents
          .where(
            (d) =>
                d.path != null &&
                p.equals(d.path!, targetPath) &&
                d.id != ref.read(workspaceProvider).activeId,
          )
          .firstOrNull;
      if (duplicate != null) {
        _toast(_l10n.pathConflict);
        return false;
      }
      final service = ref.read(documentSaveServiceProvider);
      final plan = await service.prepare(
        text: text,
        sourcePath: sourcePath,
        targetPath: targetPath,
      );
      final copying = plan.copying;
      if (plan.needsCollection) {
        final inventory = plan.inventory!;
        if (!mounted || !await _confirmResourceIssues(inventory)) return false;
        var download = false;
        if (inventory.items.any(
          (i) => i.availability == ResourceAvailability.remote,
        )) {
          final decision = await _resourceCollectionChoice(
            _l10n.saveAs,
            inventory,
            standalone: true,
          );
          if (decision == null) return false;
          download = decision;
        }
        final result = await _retryIncomplete(
          (allow) => _resourceWork.run(
            _l10n.saveChanges,
            (token, progress) => _withResourceAccess(
              () => service.commit(
                plan,
                downloadRemote: download,
                allowIncomplete: allow,
                cancellation: token,
                onProgress: progress,
              ),
              directory: p.dirname(targetPath),
            ),
          ),
          allowIncomplete:
              inventory.unresolved.isNotEmpty ||
              inventory.unsupported.isNotEmpty,
        );

        text = result.text;
        if (result.issues.isNotEmpty && mounted) {
          await _showResourceIssues(
            result.issues.map(_resourceIssueText).toList(),
          );
        }
      } else {
        await _withResourceAccess(
          () => service.commit(plan),
          directory: p.dirname(targetPath),
        );
      }
      if (!mounted) return true;
      if (copying) {
        _snapshot();
        _workspace.add(text: text, saved: text, path: targetPath);
        _loadActive();
      } else {
        if (_workspace.active == null) {
          _workspace.add(text: text, saved: text, path: targetPath);
        }
        _path = targetPath;
        _saved = text;
        if (_controller.text != text) {
          _switchingDocument = true;
          _controller.text = text;
          _switchingDocument = false;
          _changed();
        }
      }
      await _persist();
      return true;
    } on ResourceCancelled {
      if (mounted) {
        _toast(_l10n.message(AppMessage.saveCancelled));
      }
      return false;
    } catch (e) {
      _error(e);
      return false;
    }
  }
}
