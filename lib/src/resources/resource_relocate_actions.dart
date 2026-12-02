part of '../../main.dart';

// Resource relocation, download, and cleanup operations
extension _ResourceRelocateActions on _MarkerHomeState {
  Future<void> _relocateResource(
    String source, {
    bool copy = false,
    int? referenceStart,
  }) async {
    final images = await _pickResourceImages(multiple: false);
    final image = images.firstOrNull;
    if (_isMobile) copy = true;
    if (image == null || !mounted) return;
    final before = parseResourceReferences(_controller.text).images;
    final ordinal = before.indexWhere(
      (r) => referenceStart != null
          ? r.start == referenceStart
          : r.source == source,
    );
    if (!await _ensureResourceDocument(requireWorkspace: true)) return;
    final after = parseResourceReferences(_controller.text).images;
    if (ordinal >= 0 && ordinal < after.length) {
      source = after[ordinal].source;
      referenceStart = after[ordinal].start;
    }
    copy = true; // Local replacements always belong to the document's assets.
    final newReference = await _resourceWork.run(
      _l10n.message(AppMessage.updatingImage),
      (token, progress) async {
        if (copy) {
          return (await _withResourceAccess(
            () async => _resources.importImage(
              _path!,
              ResourceInput(
                name: image.name,
                path: _isMobile ? null : image.path,
                bytes: _isMobile ? await image.readAsBytes() : null,
              ),
            ),
          )).reference;
        }
        await _resources.readImage(
          ResourceInput(
            name: image.name,
            path: _isMobile ? null : image.path,
            bytes: _isMobile ? await image.readAsBytes() : null,
          ),
        );
        return resourceReference(image.path, _path!);
      },
    );
    _setResourceText(
      parseResourceReferences(_controller.text).rewrite(_controller.text, {
        source: newReference,
      }, referenceStart: referenceStart),
    );
    _focus.requestFocus();
  }

  Future<void> _downloadResource(String source, {int? referenceStart}) async {
    if (!await _ensureResourceDocument(requireWorkspace: true)) return;
    final image = await _resourceWork.run(
      _l10n.message(AppMessage.downloadingImage),
      (token, progress) async {
        final input = await _resources.download(source, token);
        token.check();
        return _withResourceAccess(() => _resources.importImage(_path!, input));
      },
    );
    _setResourceText(
      parseResourceReferences(_controller.text).rewrite(_controller.text, {
        source: image.reference,
      }, referenceStart: referenceStart),
    );
  }

  Future<void> _cleanResources() async {
    if (_path == null) return;
    final candidates = await _resources.unused(_path!, _resourceDrafts);
    if (!mounted) return;
    if (candidates.isEmpty) {
      _toast(
        _l10n.message(
          AppMessage
              .noSafeCleanupCandidatesSavedAndSharedReferencesAreProtected,
        ),
      );
      return;
    }
    final confirmed = await showMarkerDialog<bool>(
      context: context,
      builder: (context) => MarkerDialog(
        width: 520,
        title: Text(_l10n.message(AppMessage.moveToTrash2)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_l10n.message(AppMessage.unreferencedImagesDescription)),
            const SizedBox(height: 12),
            for (final item in candidates)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: Image.file(
                        File(item.path),
                        fit: BoxFit.cover,
                        cacheWidth: 80,
                        errorBuilder: (_, _, _) =>
                            const Icon(CupertinoIcons.photo),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item.name} · ${(item.size / 1024).ceil()} KB',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          MarkerDialogButton(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: Text(_l10n.message(AppMessage.moveToTrash3)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final moved = await _resourceWork.run(
      _l10n.message(AppMessage.cleaningResources),
      (token, progress) async {
        var moved = 0;
        for (var i = 0; i < candidates.length; i++) {
          token.check();
          progress(ResourceProgress(i, candidates.length, candidates[i].name));
          moved += await _resources.trashUnused(
            _path!,
            [candidates[i]],
            _resourceDrafts,
            ref.read(resourcePlatformProvider).trash,
          );
        }
        return moved;
      },
    );
    _toast(
      _l10n.message(
        AppMessage.valueImagesMovedToTrashReferencedOrModifiedResourcesAreKept,
        {"p0": moved},
      ),
    );
  }
}

// New folder and rename document operations
extension _ResourceCleanupActions on _MarkerHomeState {
  Future<void> _newDocumentFolder() async {
    final parent =
        desktopWindow && defaultTargetPlatform == TargetPlatform.macOS
        ? await ref
              .read(resourcePlatformProvider)
              .authorizeDirectory(
                languageTag: _languageTag,
                _path == null ? Directory.current.path : p.dirname(_path!),
              )
        : await getDirectoryPath(
            confirmButtonText: _l10n.message(AppMessage.chooseLocation),
          );
    if (parent == null || !mounted) return;
    final name = await _resourceText(
      _l10n.message(AppMessage.newDocumentFolder2),
      _l10n.message(AppMessage.folderName),
    );
    if (name == null || !mounted) return;
    final path = await NewDocumentService().create(
      parent,
      name,
      matchingFolder: true,
    );
    _snapshot();
    _workspace.add(text: '', saved: '', path: path);
    _loadActive();
    await _persist();
    _focus.requestFocus();
  }

  Future<void> _renameResourceDocument() async {
    if (_path != null && await DocumentWorkspace.isManaged(_path!)) {
      final existingRoot = ref.read(folderRootProvider).asData?.value;
      if (existingRoot == null) {
        ref.read(folderTreeVisibleProvider.notifier).hide();
      }
      final mobileRoot = await ref.read(mobileDocumentsRootProvider);
      await ref
          .read(folderRootProvider.notifier)
          .open(
            p.dirname(_path!),
            internal: mobileRoot != null && p.isWithin(mobileRoot, _path!),
          );
      await _changeWorkspaceFolder(_path!, 'rename', document: true);
      return;
    }
    if (_path == null) return;
    final name = await _resourceText(
      _l10n.message(AppMessage.renameDocument2),
      _l10n.message(AppMessage.documentName),
      initial: p.basename(_path!),
    );
    if (name == null || !mounted) return;
    if (p.basename(name) != name ||
        RegExp(r'[<>:"/\\|?*]').hasMatch(name) ||
        name == '.' ||
        name == '..') {
      throw const ResourceFailure.localized(AppMessage.invalidDocumentName);
    }
    final filename =
        RegExp(r'\.(md|markdown)$', caseSensitive: false).hasMatch(name)
        ? name
        : '$name.md';
    final target = p.join(p.dirname(_path!), filename);
    if (target == _path) return;
    final confirm = await showMarkerDialog<bool>(
      context: context,
      builder: (context) => MarkerDialog(
        title: Text(_l10n.message(AppMessage.saveAndRename)),
        content: Text(
          _l10n.message(AppMessage.renameDocumentResourcesDescription),
        ),
        actions: [
          MarkerDialogButton(
            primary: true,
            onPressed: () => Navigator.pop(context, true),
            child: Text(_l10n.message(AppMessage.rename2)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final result = await _resourceWork.run(
      _l10n.message(AppMessage.renamingDocument),
      (token, progress) => _withResourceAccess(
        () => _resources.renameDocument(
          sourcePath: _path!,
          targetPath: target,
          text: _controller.text,
        ),
      ),
    );
    _path = target;
    _saved = result;
    _setResourceText(result);
    await _persist();
    if (desktopWindow) await windowManager.setTitle(_name);
  }
}

// Package document and images into ZIP
extension _ResourcePackageActions on _MarkerHomeState {
  Future<void> _packageResources() async {
    if (!await _ensureResourceDocument() || !mounted) return;
    final inventory = await _resources.scan(_controller.text, _path);
    final download = await _resourceCollectionChoice(
      _l10n.message(AppMessage.packageDocumentAndImages2),
      inventory,
      standalone: true,
    );
    if (download == null ||
        !await _confirmResourceIssues(inventory) ||
        !mounted) {
      return;
    }
    final target = await _chooseSaveLocation(
      suggestedName: '${p.basenameWithoutExtension(_path!)}.zip',
      acceptedTypeGroups: [
        const XTypeGroup(label: 'ZIP', extensions: ['zip']),
      ],
    );
    if (target == null) return;
    final issues = await _retryIncomplete(
      (allow) => _resourceWork.run(
        _l10n.message(AppMessage.packagingDocument),
        (token, progress) => _resources.package(
          text: _controller.text,
          sourcePath: _path!,
          zipPath: target.path,
          downloadRemote: download,
          allowIncomplete: allow,
          cancellation: token,
          onProgress: progress,
        ),
      ),
      allowIncomplete:
          inventory.unresolved.isNotEmpty || inventory.unsupported.isNotEmpty,
    );
    if (issues.isNotEmpty) {
      await _showResourceIssues(issues.map(_resourceIssueText).toList());
      _toast(
        _l10n.message(
          AppMessage.packageCreatedWithReferencesThatStillNeedRepair,
        ),
      );
      return;
    }
    _toast(_l10n.message(AppMessage.currentDocumentAndImagesPackaged));
  }
}
