part of '../../main.dart';

extension _ImageSettingsActions on _MarkerHomeState {
  Future<ResourceInput> _optimizedInput(
    ResourceInput input,
    List<int> bytes,
    WorkflowPreferences preferences, {
    bool required = false,
  }) async {
    try {
      final result = await optimizeImage(
        Uint8List.fromList(bytes),
        maxSide: preferences.maxImageSide,
        quality: preferences.imageQuality,
      );
      if (!result.resized && result.bytes.length >= bytes.length) {
        return ResourceInput(
          name: input.name,
          bytes: Uint8List.fromList(bytes),
        );
      }
      return ResourceInput(
        name:
            '${p.basenameWithoutExtension(input.name)}-optimized.${result.extension}',
        bytes: result.bytes,
      );
    } on FormatException {
      if (required) {
        throw const ResourceFailure.localized(
          AppMessage.imageOptimizationUnsupported,
        );
      }
      // Animation/vector or unsupported format: preserve the import unchanged.
      return ResourceInput(name: input.name, bytes: Uint8List.fromList(bytes));
    }
  }

  Future<void> _imageSettings([ResourceItem? item]) async {
    _focus.unfocus();
    await ref.read(workflowPreferencesProvider.notifier).ready;
    if (!mounted) return;
    final references = parseResourceReferences(_controller.text).images;
    final reference = item == null
        ? null
        : references
              .where(
                (r) =>
                    (item.referenceStart == null ||
                        r.start == item.referenceStart) &&
                    (r.source == item.source ||
                        resolveResourceUri(r.source, _path) ==
                            resolveResourceUri(item.source, _path)),
              )
              .firstOrNull;
    final documentId = _workspace.active?.id;
    final originalText = _controller.text;
    final result = await showMarkerDialog<ImageSettingsResult>(
      context: context,
      builder: (_) => ImageSettingsPanel(
        initial: ref.read(workflowPreferencesProvider),
        width: imageDisplayWidth(reference?.title),
        forImage: reference != null,
        canOptimize:
            reference != null &&
            item?.availability == ResourceAvailability.local,
      ),
    );
    if (result == null || !mounted) return;
    await ref
        .read(workflowPreferencesProvider.notifier)
        .update((_) => result.preferences);
    if (item == null || _workspace.active?.id != documentId) return;
    if (reference != null && _controller.text != originalText) {
      _toast(_l10n.message(AppMessage.remainingWorkStopped));
      return;
    }
    await _action(() async {
      var source = item.source;
      var matchedSource = item.source;
      var referenceStart = reference?.start;
      if (result.optimize) {
        final originalUri = resolveResourceUri(item.source, _path);
        final ordinal = reference == null ? -1 : references.indexOf(reference);
        if (!await _ensureResourceDocument(requireWorkspace: true) ||
            !mounted) {
          return;
        }
        final remapped = parseResourceReferences(_controller.text).images;
        if (ordinal >= 0 && ordinal < remapped.length) {
          matchedSource = remapped[ordinal].source;
          referenceStart = remapped[ordinal].start;
        }
        final uri = originalUri;
        if (uri.scheme != 'file') return;
        final path = File.fromUri(uri).path;
        final input = ResourceInput(name: p.basename(path), path: path);
        final managed = await _resourceWork.run(
          _l10n.message(AppMessage.compressImages),
          (token, progress) async {
            final bytes = await _withResourceAccess(
              () => _resources.readImage(input),
              directory: p.dirname(path),
            );
            final optimized = await _optimizedInput(
              input,
              bytes,
              result.preferences,
              required: true,
            );
            token.check();
            return _withResourceAccess(
              () => _resources.importImage(_path!, optimized),
            );
          },
        );
        source = managed.reference;
      }
      var text = _controller.text;
      final current = parseResourceReferences(text).images;
      for (final image in current.reversed) {
        if (referenceStart != null && image.start != referenceStart) continue;
        if (image.source != matchedSource &&
            resolveResourceUri(image.source, _path) !=
                resolveResourceUri(matchedSource, _path)) {
          continue;
        }
        final updated = ImageReference(
          start: image.start,
          end: image.end,
          source: source,
          alt: image.alt,
          rawAlt: image.rawAlt,
          title: imageWidthTitle(image.title, result.width),
        );
        text = text.replaceRange(
          image.start,
          image.end,
          updated.markdown(source),
        );
      }
      _setResourceText(text);
    });
  }
}
