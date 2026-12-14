part of '../../main.dart';

extension _HomePreview on _MarkerHomeState {
  void _preservePreviewPosition() {
    if (_switchingDocument ||
        _restoringDocumentSession ||
        _restoring ||
        _mode != 1 ||
        !_previewScroll.hasClients ||
        _previewScroll.position.isScrollingNotifier.value) {
      return;
    }
    final bookmark = _previewAnchors.captureViewport(_previewScroll);
    if (bookmark == null) return;
    final serial = ++_previewLayoutSerial;
    final document = _workspace.active?.id;
    _linkedScroll.beginContentUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != _previewLayoutSerial) return;
      _linkedScroll.finishContentUpdate(() {
        if (document == _workspace.active?.id && _mode == 1) {
          _previewAnchors.restoreViewport(_previewScroll, bookmark);
        }
      });
    });
  }

  double? _mapContentScroll(bool fromEditor, double offset) {
    if (ref.read(previewRenderProvider) != _controller.text) return null;
    final field = _editable();
    if (field == null ||
        !_editorScroll.hasClients ||
        !_previewScroll.hasClients) {
      return null;
    }
    final blocks = _previewAnchors.positions(_previewScroll);
    if (blocks.isEmpty) return null;
    _lineIndex.update(_controller.text);
    final signature = (
      _controller.text,
      field.size,
      field.preferredLineHeight,
      _anchorLines,
    );
    if (signature != _editorAnchorSignature) {
      _editorAnchorOffsets = [
        for (final line in _anchorLines)
          field
                  .getLocalRectForCaret(
                    TextPosition(
                      offset: _lineIndex.start(
                        line.clamp(0, _lineIndex.length - 1),
                      ),
                    ),
                  )
                  .top +
              _editorScroll.offset,
      ];
      _editorAnchorSignature = signature;
    }
    return _contentScrollMap.map(
      fromEditor: fromEditor,
      offset: offset,
      preview: blocks,
      editor: _editorAnchorOffsets,
      editorExtent: _editorScroll.position.maxScrollExtent,
      previewExtent: _previewScroll.position.maxScrollExtent,
    );
  }

  Widget _buildPreview({
    required String source,
    required MarkerColors c,
    required BuildContext context,
  }) {
    if (_anchorSource != source) {
      final nodes = md.Document(
        extensionSet: md.ExtensionSet.gitHubFlavored,
        blockSyntaxes: [MermaidSyntax(), MathBlockSyntax()],
        inlineSyntaxes: [TextColorSyntax(), MathInlineSyntax()],
      ).parseLines(source.split('\n'));
      _anchorLines = markdownBlockLines(source, nodes);
      _anchorSource = source;
    }
    return SelectionArea(
      contextMenuBuilder: markerPreviewContextMenu,
      child: LinkedScrollRegion(
        link: _linkedScroll,
        controller: _previewScroll,
        child: RepaintBoundary(
          child: ColoredBox(
            color: c.bgPreview,
            child: SizedBox.expand(
              child: AnchoredMarkdown(
                sourceLines: _anchorLines,
                anchors: _previewAnchors,
                reuseIdentity: (
                  _path,
                  _imageEpoch,
                  _serif,
                  Theme.of(context),
                  Localizations.localeOf(context),
                  ref.watch(mermaidPreviewEnabledProvider),
                ),
                key: const Key('preview'),
                extensionSet: md.ExtensionSet.gitHubFlavored,
                controller: _previewScroll,
                blockSyntaxes: [MermaidSyntax(), MathBlockSyntax()],
                inlineSyntaxes: [TextColorSyntax(), MathInlineSyntax()],
                builders: {
                  'text-color': TextColorBuilder(),
                  'math-inline': MathBuilder(),
                  'math-block': MathBuilder(block: true),
                  'mermaid': MermaidBuilder(
                    enabled: ref.watch(mermaidPreviewEnabledProvider),
                  ),
                },
                onTapLink: (text, href, title) async {
                  if (href == null) return;
                  try {
                    if (href.startsWith('#')) {
                      final anchor = decodeHeadingFragment(
                        Uri.tryParse(href)?.fragment ?? '',
                      );
                      final heading = headingAnchors(
                        documentOutline(source),
                      )[anchor];
                      if (heading != null) {
                        _selectHeading(heading);
                        return;
                      }
                      if (!href.startsWith('#fn')) {
                        _toast(_l10n.message(AppMessage.checkMissingAnchor));
                        return;
                      }
                      if (_previewScroll.hasClients) {
                        _linkedScroll.takeControl(_previewScroll);
                        await _previewScroll.animateTo(
                          href.startsWith('#fnref')
                              ? 0
                              : _previewScroll.position.maxScrollExtent,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                        );
                      }
                      return;
                    }
                    final uri = resolveDocumentUri(href, _path);
                    if (![
                      'http',
                      'https',
                      'mailto',
                      'file',
                    ].contains(uri.scheme)) {
                      _toast(_l10n.message(AppMessage.unsupportedLinkType));
                      return;
                    }
                    if (!await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    )) {
                      throw LocalizedMessageError(AppMessage.cannotOpenLink);
                    }
                  } catch (e) {
                    _error(e);
                  }
                },
                sizedImageBuilder: (config) {
                  final uri = config.uri;
                  final alt = config.alt;
                  final resolved = resolveResourceUri(uri.toString(), _path);
                  Widget failure(
                    BuildContext context,
                    Object error,
                    StackTrace? stack,
                  ) {
                    String reason;
                    if (resolved.scheme != 'file') {
                      reason = _l10n.webImageLoadFailed;
                    } else if (error is FileSystemException &&
                        [
                          1,
                          13,
                          if (Platform.isWindows) 5,
                        ].contains(error.osError?.errorCode)) {
                      reason = _l10n.message(AppMessage.cannotAccessImage);
                    } else if (error is FileSystemException &&
                        [2, 3].contains(error.osError?.errorCode)) {
                      reason = _l10n.imageNotFound;
                    } else {
                      reason = _l10n.message(
                        AppMessage.cannotDecodeImageCheckItsFormatOrIntegrity,
                      );
                    }
                    return Text(
                      '${alt ?? ''} · $reason',
                      style: TextStyle(color: c.textSecondary),
                    );
                  }

                  final identity = (resolved.toString(), _imageEpoch);
                  final width =
                      imageDisplayWidth(config.title)?.toDouble() ??
                      config.width;
                  if (resolved.scheme == 'file') {
                    return _resourcePreviewTarget(
                      StablePreviewImage(
                        identity: identity,
                        onGeometryChange: _preservePreviewPosition,
                        provider: () async => FileImage(File.fromUri(resolved)),
                        width: width,
                        height: config.height,
                        builder: (placeholder) => Image.file(
                          File.fromUri(resolved),
                          key: ValueKey((
                            identity,
                            config.width,
                            config.height,
                            config.title,
                          )),
                          width: width,
                          height: config.height,
                          gaplessPlayback: true,
                          frameBuilder: (_, child, frame, synchronous) =>
                              frame == null ? placeholder : child,
                          errorBuilder: (context, error, stack) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              failure(context, error, stack),
                              CupertinoButton(
                                minimumSize: const Size(0, 28),
                                onPressed: () => _action(
                                  () => _relocateResource(uri.toString()),
                                ),
                                child: Text(
                                  _l10n.message(AppMessage.locateImage),
                                ),
                              ),
                              CupertinoButton(
                                onPressed: () => _action(() async {
                                  await _authorizeResourceFolder(
                                    p.dirname(File.fromUri(resolved).path),
                                  );
                                  await FileImage(
                                    File.fromUri(resolved),
                                  ).evict();
                                  _imageEpoch++;
                                }),
                                child: Text(_l10n.allowImageFolderAndRetry),
                              ),
                            ],
                          ),
                        ),
                      ),
                      uri,
                      alt,
                    );
                  }
                  if (['http', 'https'].contains(resolved.scheme)) {
                    return _resourcePreviewTarget(
                      StablePreviewImage(
                        identity: identity,
                        onGeometryChange: _preservePreviewPosition,
                        provider: () => ResourceNetworkImage.providerFor(
                          resolved.toString(),
                        ),
                        width: width,
                        height: config.height,
                        builder: (placeholder) => ResourceNetworkImage(
                          width: width,
                          imageUrl: resolved.toString(),
                          key: ValueKey((
                            identity,
                            config.width,
                            config.height,
                            config.title,
                          )),
                          height: config.height,
                          placeholder: (_, _) => placeholder,
                          retryBuilder: (context, url, error, retry) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              failure(context, error, null),
                              CupertinoButton(
                                minimumSize: const Size(0, 28),
                                onPressed: retry,
                                child: Text(
                                  _l10n.message(AppMessage.reloadImage),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      uri,
                      alt,
                    );
                  }
                  return Text(
                    _l10n.message(
                      AppMessage.saveTheDocumentToResolveRelativeImages,
                    ),
                  );
                },
                data: source,
                selectable: false,
                padding: MarkerStyle.documentPadding,
                styleSheet: MarkerMarkdownStyle.build(context).copyWith(
                  p: TextStyle(
                    fontFamily: _serif ? 'New York' : MarkerFonts.ui,
                    fontFamilyFallback: _serif
                        ? MarkerFonts.serifFallback
                        : MarkerFonts.fallback,
                    fontSize: 15,
                    height: 1.7,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
