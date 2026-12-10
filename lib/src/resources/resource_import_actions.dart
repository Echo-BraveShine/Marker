part of '../../main.dart';

// Drop zone handling for desktop drag-and-drop
extension _ResourceDropZoneActions on _MarkerHomeState {
  Widget _resourceDropZone(Widget child) {
    if (!desktopWindow) return child;
    final state = ref.watch(
      resourceUiProvider.select((s) => (busy: s.busy, dropHover: s.dropHover)),
    );
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return DropTarget(
      key: const Key('resource-drop-zone'),
      enable:
          !_busy &&
          !_restoring &&
          !state.busy &&
          (ModalRoute.of(context)?.isCurrent ?? true),
      onDragEntered: (_) => _resourceWork.setDropHover(true),
      onDragExited: (_) => scheduleMicrotask(() {
        // DropTarget also emits exit while disabling itself during a rebuild.
        if (mounted) _resourceWork.setDropHover(false);
      }),
      onDragDone: _dropResourceFiles,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (state.dropHover)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  key: const Key('resource-drop-hint'),
                  margin: const EdgeInsets.all(10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.bgWindow.withValues(alpha: .9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.textAccent, width: 2),
                  ),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontFamily: MarkerFonts.ui,
                      decoration: TextDecoration.none,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.photo_on_rectangle,
                          size: 32,
                          color: colors.textAccent,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _l10n.message(AppMessage.dropToImportImages),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _l10n.message(
                            AppMessage.copyToDocumentAssetsOriginalsAreKept,
                          ),
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Resource access helpers and properties
extension _ResourceAccessHelpers on _MarkerHomeState {
  DocumentResourceService get _resources => ref.read(resourceServiceProvider);
  ResourceController get _resourceWork => ref.read(resourceUiProvider.notifier);

  Iterable<ResourceDraft> get _resourceDrafts => ref
      .read(workspaceProvider)
      .documents
      .expand(
        (doc) => [
          ResourceDraft(
            doc.path,
            doc.id == ref.read(workspaceProvider).activeId
                ? _controller.text
                : doc.text,
          ),
          ResourceDraft(doc.path, doc.saved),
        ],
      );

  Future<bool> _ensureResourceDocument({bool requireWorkspace = false}) async {
    if (_path != null) {
      return !requireWorkspace || await _ensureDocumentWorkspace();
    }
    if (!mounted) return false;
    final confirm = await showMarkerDialog<bool>(
      context: context,
      builder: (context) => MarkerDialog(
        title: Text(_l10n.message(AppMessage.saveTheDocumentFirst)),
        content: Text(_l10n.message(AppMessage.saveBeforeImportImages)),
        actions: [
          MarkerDialogButton(
            primary: true,
            onPressed: () => Navigator.pop(context, true),
            child: Text(_l10n.message(AppMessage.saveAndContinue)),
          ),
        ],
      ),
    );
    if (confirm != true || !await _save()) return false;
    return !requireWorkspace || await _ensureDocumentWorkspace();
  }

  Future<void> _authorizeResourceFolder([String? requiredPath]) async {
    final expected = requiredPath ?? (_path == null ? null : p.dirname(_path!));
    if (expected == null) return;
    String? selected;
    if (desktopWindow && defaultTargetPlatform == TargetPlatform.macOS) {
      selected = await ref
          .read(resourcePlatformProvider)
          .authorizeDirectory(expected, languageTag: _languageTag);
    } else {
      selected = await getDirectoryPath(
        initialDirectory: expected,
        confirmButtonText: _l10n.message(AppMessage.allowFolderAccess2),
      );
    }
    if (selected == null) throw ResourceCancelled();
    if (!p.equals(p.normalize(selected), p.normalize(expected)) &&
        !p.isWithin(selected, expected)) {
      throw const ResourceFailure.localized(
        AppMessage.chooseTheContainingFolderOrOneOfItsParentFolders,
      );
    }
    _imageEpoch++;
    _previewSignature = null;
    _resourceWork.refresh();
    if (mounted) {
      _toast(_l10n.message(AppMessage.folderAccessGranted));
    }
  }

  Future<T> _withResourceAccess<T>(
    Future<T> Function() operation, {
    String? directory,
  }) async {
    try {
      return await operation();
    } on FileSystemException catch (error) {
      if (defaultTargetPlatform != TargetPlatform.macOS ||
          ![1, 13].contains(error.osError?.errorCode) ||
          (_path == null && directory == null)) {
        rethrow;
      }
      await _authorizeResourceFolder(directory ?? p.dirname(_path!));
      return operation();
    }
  }
}

// Resource import operations: file selection, clipboard, drag-and-drop
extension _ResourceImportActions on _MarkerHomeState {
  Future<void> _importPictures() async {
    if (_busy || _restoring) return;
    final owner = ref.read(workspaceProvider).activeId;
    final files = await _pickResourceImages();
    if (files.isEmpty || !mounted) return;
    if (ref.read(workspaceProvider).activeId != owner) {
      _toast(_l10n.message(AppMessage.theDocumentChangedImportTheImagesAgain));
      return;
    }
    await _action(
      () async => _importResourceInputs([
        for (final file in files)
          if (_isMobile)
            ResourceInput(name: file.name, bytes: await file.readAsBytes())
          else
            ResourceInput(name: file.name, path: file.path),
      ]),
    );
  }

  Future<void> _pasteResourceOrText({bool preferImage = false}) async {
    if (_busy || _restoring) return;
    final owner = _workspace.active?.id;
    final plain = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || owner != _workspace.active?.id) return;
    try {
      List<String> files = const [];
      try {
        files = await Pasteboard.files();
      } on MissingPluginException {
        /* Plain text still works. */
      }
      if (!mounted || owner != _workspace.active?.id) return;
      final images = files
          .where(
            (path) => resourceImageExtensions.contains(
              p.extension(path).toLowerCase().replaceFirst('.', ''),
            ),
          )
          .toList();
      if (images.isNotEmpty) {
        await _action(
          () => _importResourceInputs([
            for (final path in images)
              ResourceInput(name: p.basename(path), path: path),
          ]),
        );
        return;
      }
      if (!preferImage && plain?.text?.isNotEmpty == true) {
        if (mounted) _insertResourceText(plain!.text!, smartPaste: true);
        return;
      }
      final image = await Pasteboard.image;
      if (!mounted || owner != _workspace.active?.id) return;
      if (image != null && image.isNotEmpty && mounted) {
        final name =
            'Screenshot-${DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-')}.png';
        await _action(
          () =>
              _importResourceInputs([ResourceInput(name: name, bytes: image)]),
        );
      } else if (plain?.text?.isNotEmpty == true) {
        if (mounted) _insertResourceText(plain!.text!, smartPaste: true);
      } else if (mounted) {
        _toast(_l10n.message(AppMessage.noTextOrImageToPaste));
      }
    } on MissingPluginException {
      if (plain?.text?.isNotEmpty == true &&
          mounted &&
          owner == _workspace.active?.id) {
        _insertResourceText(plain!.text!, smartPaste: true);
      } else if (mounted) {
        _toast(
          _l10n.message(
            AppMessage.clipboardImagesAreUnavailableInThisEnvironment,
          ),
        );
      }
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  Future<void> _dropResourceFiles(DropDoneDetails details) async {
    _resourceWork.setDropHover(false);
    if (_busy ||
        _restoring ||
        ref.read(resourceUiProvider).busy ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    final editable = _editable();
    if (editable != null &&
        (editable.localToGlobal(Offset.zero) & editable.size).contains(
          details.globalPosition,
        )) {
      final position = editable.getPositionForPoint(details.globalPosition);
      _controller.selection = TextSelection.collapsed(
        offset: position.offset.clamp(0, _controller.text.length),
      );
    }
    await _action(() async {
      final owner = ref.read(workspaceProvider).activeId;
      final access = <Uint8List>[];
      try {
        final inputs = <ResourceInput>[];
        for (final item in details.files.whereType<DropItemFile>()) {
          final bookmark = item.extraAppleBookmark;
          if (bookmark != null &&
              bookmark.isNotEmpty &&
              defaultTargetPlatform == TargetPlatform.macOS) {
            try {
              if (await DesktopDrop.instance
                  .startAccessingSecurityScopedResource(bookmark: bookmark)) {
                access.add(bookmark);
              }
            } on PlatformException catch (error) {
              // The OS may already have granted read access through the drag.
              // Try reading; only request a folder if that actually fails.
              debugPrint('Dropped file bookmark unavailable: ${error.code}');
            }
          }
          if (!resourceImageExtensions.contains(
            p.extension(item.name).toLowerCase().replaceFirst('.', ''),
          )) {
            continue;
          }
          inputs.add(
            item.path.isEmpty
                ? ResourceInput(
                    name: item.name,
                    bytes: await item.readAsBytes(),
                  )
                : ResourceInput(name: item.name, path: item.path),
          );
        }
        if (inputs.isEmpty) {
          final raw = details.rawText?.trim() ?? '';
          final portalDenied =
              details.files.isEmpty &&
              raw.isNotEmpty &&
              !raw.contains('\n') &&
              !raw.startsWith('#') &&
              !(Uri.tryParse(raw)?.hasScheme ?? false);
          _toast(
            portalDenied
                ? _l10n.message(AppMessage.dropAccessDenied)
                : _l10n.message(AppMessage.dropPNGJPEGGIFWebPOrBMPImages),
          );
          return;
        }
        if (!mounted || ref.read(workspaceProvider).activeId != owner) return;
        await _importResourceInputs(inputs);
      } finally {
        for (final bookmark in access) {
          try {
            await DesktopDrop.instance.stopAccessingSecurityScopedResource(
              bookmark: bookmark,
            );
          } on PlatformException catch (error) {
            debugPrint('Dropped file bookmark release failed: ${error.code}');
          }
        }
      }
    });
  }

  Future<void> _insertNetworkImage() async {
    final address = await _resourceText(
      _l10n.message(AppMessage.insertWebImage2),
      'https://…',
    );
    if (address == null || !mounted) return;
    final uri = Uri.tryParse(address);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      _error(
        const ResourceFailure.localized(
          AppMessage.enterAValidHTTPOrHTTPSImageURL,
        ),
      );
      return;
    }
    _insertResourceText(
      imageMarkdown(_l10n.message(AppMessage.imageDescription), uri.toString()),
    );
  }
}
