part of '../../main.dart';

// Resource menu and operation handlers
extension _ResourceMenuActions on _MarkerHomeState {
  Future<void> _resourceMenu() async {
    final choice =
        await _resourceChoice(_l10n.message(AppMessage.documentResources), [
          (
            'import',
            _l10n.message(AppMessage.importImagesCopyOriginals),
            CupertinoIcons.photo,
          ),
          if (!_isMobile)
            (
              'reference',
              _l10n.message(AppMessage.linkOriginalLocation),
              CupertinoIcons.link,
            ),
          (
            'paste',
            _l10n.message(AppMessage.pasteImage),
            CupertinoIcons.doc_on_clipboard,
          ),
          (
            'network',
            _l10n.message(AppMessage.insertWebImage),
            CupertinoIcons.globe,
          ),
          (
            'collect',
            _l10n.message(AppMessage.organizeDocumentImages),
            CupertinoIcons.folder_badge_plus,
          ),
          (
            'cleanup',
            _l10n.message(AppMessage.cleanUnusedResources),
            CupertinoIcons.trash,
          ),
          if (!_isMobile)
            (
              'authorize',
              _l10n.message(AppMessage.allowFolderAccess),
              CupertinoIcons.lock_open,
            ),
          if (!_isMobile)
            (
              'folder',
              _l10n.message(AppMessage.newDocumentFolder),
              CupertinoIcons.folder,
            ),
          if (_path != null)
            (
              'rename',
              _l10n.message(AppMessage.renameDocument),
              CupertinoIcons.pencil,
            ),
          if (resourcePackageExportEnabled && !_isMobile)
            (
              'package',
              _l10n.message(AppMessage.packageDocumentAndImages),
              CupertinoIcons.archivebox,
            ),
          (
            'image-settings',
            _l10n.message(AppMessage.imageSettings),
            CupertinoIcons.slider_horizontal_3,
          ),
        ]);
    if (!mounted) return;
    switch (choice) {
      case 'image-settings':
        await _imageSettings();
      case 'import':
        await _importPictures();
      case 'reference':
        await _importPictures(referenceOnly: true);
      case 'paste':
        await _pasteResourceOrText(preferImage: true);
      case 'network':
        await _insertNetworkImage();
      case 'collect':
        await _action(_organizeResources);
      case 'cleanup':
        await _action(_cleanResources);
      case 'authorize':
        await _action(() => _authorizeResourceFolder());
      case 'folder':
        await _action(_newDocumentFolder);
      case 'rename':
        await _action(_renameResourceDocument);
      case 'package':
        await _action(_packageResources);
    }
  }

  Future<void> _organizeResources() async {
    if (!await _ensureResourceDocument() || !mounted) return;
    final inventory = await _resources.scan(_controller.text, _path);
    final download = await _resourceCollectionChoice(
      _l10n.message(AppMessage.organizeDocumentImages2),
      inventory,
    );
    if (download == null || !mounted) return;
    final result = await _resourceWork.run(
      _l10n.message(AppMessage.organizingImages),
      (token, progress) => _withResourceAccess(
        () => _resources.collect(
          text: _controller.text,
          documentPath: _path!,
          downloadRemote: download,
          cancellation: token,
          onProgress: progress,
        ),
      ),
    );
    if (!mounted) return;
    _setResourceText(result.text);
    final saved = await _save();
    if (result.issues.isNotEmpty) {
      await _showResourceIssues(result.issues.map(_resourceIssueText).toList());
    } else {
      _toast(
        saved
            ? _l10n.message(AppMessage.imagesOrganizedOriginalFilesKept)
            : _l10n.message(
                AppMessage.imagesOrganizedInTheEditorSaveTheDocument,
              ),
      );
    }
  }

  void _setResourceText(String text) {
    final selection = _controller.selection;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: selection.isValid
            ? selection.extentOffset.clamp(0, text.length)
            : 0,
      ),
    );
    _imageEpoch++;
    _resourceWork.refresh();
  }

  Future<void> _resourceItemMenu(ResourceItem item) async {
    final choice = await _resourceChoice(
      item.alt.isEmpty ? _l10n.message(AppMessage.image) : item.alt,
      [
        (
          'image-settings',
          _l10n.message(AppMessage.imageSettings),
          CupertinoIcons.slider_horizontal_3,
        ),
        (
          'find',
          _l10n.message(AppMessage.locateInEditor),
          CupertinoIcons.search,
        ),
        if ([
          ResourceAvailability.local,
          ResourceAvailability.remote,
        ].contains(item.availability))
          (
            'insert',
            _l10n.message(AppMessage.insertAtCursor),
            CupertinoIcons.plus,
          ),
        if ([
          ResourceAvailability.local,
          ResourceAvailability.remote,
        ].contains(item.availability))
          (
            'open',
            _isMobile
                ? _l10n.message(AppMessage.viewImage)
                : _l10n.message(AppMessage.openImage),
            CupertinoIcons.arrow_up_right_square,
          ),
        if (item.path != null && !_isMobile)
          (
            'reveal',
            _l10n.message(AppMessage.showInFileManager),
            CupertinoIcons.folder,
          ),
        (
          'copy',
          _l10n.message(AppMessage.copyReferencePath),
          CupertinoIcons.doc_on_doc,
        ),
        (
          'locate',
          _l10n.message(AppMessage.locateImage2),
          CupertinoIcons.search,
        ),
        (
          'replace',
          _l10n.message(AppMessage.replaceWithImportedImage),
          CupertinoIcons.arrow_2_squarepath,
        ),
        if (item.availability == ResourceAvailability.remote)
          (
            'download',
            _l10n.message(AppMessage.downloadToDocumentAssets),
            CupertinoIcons.arrow_down_to_line,
          ),
        ('refresh', _l10n.message(AppMessage.reload), CupertinoIcons.refresh),
      ],
      description: item.source,
    );
    if (!mounted) return;
    switch (choice) {
      case 'image-settings':
        await _imageSettings(item);
      case 'find':
        _locateResourceInEditor(item);
      case 'insert':
        _insertResourceText(imageMarkdown(item.alt, item.source));
      case 'copy':
        await Clipboard.setData(ClipboardData(text: item.source));
        _toast(_l10n.message(AppMessage.referenceCopied));
      case 'open':
        await _previewResourceImage(item);
      case 'reveal':
        if (item.path != null) {
          await _action(
            () => ref.read(resourcePlatformProvider).reveal(item.path!),
          );
        }
      case 'locate':
        await _action(
          () => _relocateResource(
            item.source,
            referenceStart: item.referenceStart,
          ),
        );
      case 'replace':
        await _action(
          () => _relocateResource(
            item.source,
            copy: true,
            referenceStart: item.referenceStart,
          ),
        );
      case 'download':
        await _action(
          () => _downloadResource(
            item.source,
            referenceStart: item.referenceStart,
          ),
        );
      case 'refresh':
        if (item.path != null) {
          await FileImage(File(item.path!)).evict();
        } else {
          await ResourceNetworkImage.evict(item.source);
        }
        _imageEpoch++;
        _previewSignature = null;
        _resourceWork.refresh();
    }
  }
}
