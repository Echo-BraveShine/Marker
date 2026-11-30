import 'package:flutter/cupertino.dart';
import '../providers/workflow_preferences.dart';
import '../l10n/app_localizations.dart';
import '../widgets/marker_dialog.dart';

typedef ImageSettingsResult = ({
  WorkflowPreferences preferences,
  int? width,
  bool optimize,
});

class ImageSettingsPanel extends StatefulWidget {
  const ImageSettingsPanel({
    super.key,
    required this.initial,
    this.width,
    this.forImage = false,
    this.canOptimize = false,
  });
  final WorkflowPreferences initial;
  final int? width;
  final bool forImage, canOptimize;
  @override
  State<ImageSettingsPanel> createState() => _ImageSettingsPanelState();
}

class _ImageSettingsPanelState extends State<ImageSettingsPanel> {
  late WorkflowPreferences preferences = widget.initial;
  late int? width = widget.width;
  bool optimize = false;
  late final _widthInput = TextEditingController(
    text: widget.width?.toString() ?? '',
  );
  bool get validWidth =>
      _widthInput.text.trim().isEmpty ||
      ((int.tryParse(_widthInput.text) ?? 0) >= 80 &&
          (int.tryParse(_widthInput.text) ?? 9999) <= 4096);
  @override
  void dispose() {
    _widthInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget toggle(AppMessage label, bool value, ValueChanged<bool> change) =>
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.message(label),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            CupertinoSwitch(value: value, onChanged: change),
          ],
        );
    return MarkerDialog(
      width: 460,
      title: Text(l10n.message(AppMessage.imageSettings)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.forImage) ...[
            Text(l10n.imageWidth),
            const SizedBox(height: 8),
            CupertinoSlidingSegmentedControl<int>(
              groupValue: width ?? 0,
              children: {
                0: Text(l10n.message(AppMessage.automaticImageWidth)),
                if (width != null && ![320, 640, 960].contains(width))
                  width!: Text('$width'),
                320: const Text('320'),
                640: const Text('640'),
                960: const Text('960'),
              },
              onValueChanged: (value) => setState(() {
                width = value == 0 ? null : value;
                _widthInput.text = width?.toString() ?? '';
              }),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              key: const Key('image-display-width'),
              controller: _widthInput,
              keyboardType: TextInputType.number,
              placeholder: '80–4096 px',
              onChanged: (value) => setState(() {
                if (validWidth) width = int.tryParse(value);
              }),
            ),
            if (!validWidth)
              const Text('80–4096 px', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
          ],
          if (widget.canOptimize)
            toggle(
              AppMessage.compressImages,
              optimize,
              (value) => setState(() => optimize = value),
            ),
          toggle(
            AppMessage.compressOnImport,
            preferences.compressImports,
            (value) => setState(
              () => preferences = preferences.copyWith(compressImports: value),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${l10n.message(AppMessage.maximumImageSide)} · ${preferences.maxImageSide} px',
          ),
          CupertinoSlidingSegmentedControl<int>(
            groupValue: preferences.maxImageSide,
            children: {
              for (final size in {
                1024,
                1920,
                2560,
                4096,
                preferences.maxImageSide,
              }.toList()..sort())
                size: Text('$size', style: const TextStyle(fontSize: 12)),
            },
            onValueChanged: (value) {
              if (value != null) {
                setState(
                  () => preferences = preferences.copyWith(maxImageSide: value),
                );
              }
            },
          ),
          const SizedBox(height: 16),
          Text(
            '${l10n.message(AppMessage.imageQuality)} · ${preferences.imageQuality}%',
          ),
          CupertinoSlider(
            value: preferences.imageQuality.toDouble(),
            min: 40,
            max: 100,
            divisions: 12,
            onChanged: (value) => setState(
              () => preferences = preferences.copyWith(
                imageQuality: value.round(),
              ),
            ),
          ),
          Text(
            l10n.message(AppMessage.copyToDocumentAssetsOriginalsAreKept),
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        MarkerDialogButton(
          primary: true,
          onPressed: !validWidth
              ? null
              : () => Navigator.pop(context, (
                  preferences: preferences,
                  width: width,
                  optimize: optimize,
                )),
          child: Text(l10n.message(AppMessage.save)),
        ),
      ],
    );
  }
}
