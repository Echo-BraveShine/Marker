import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:path/path.dart' as p;
import '../l10n/app_localizations.dart';
import '../resources/resource_service.dart';
import '../theme/marker_colors.dart';
import '../widgets/marker_dialog.dart';
import 'new_document_service.dart';

class NewDocumentPanel extends StatefulWidget {
  const NewDocumentPanel({
    super.key,
    required this.directory,
    required this.name,
    required this.create,
    this.chooseDirectory,
  });
  final String directory, name;
  final Future<String> Function(
    String directory,
    String name,
    bool matchingFolder,
  )
  create;
  final Future<String?> Function(String current)? chooseDirectory;
  @override
  State<NewDocumentPanel> createState() => _NewDocumentPanelState();
}

class _NewDocumentPanelState extends State<NewDocumentPanel> {
  late final _name = TextEditingController(text: widget.name);
  late String _directory = widget.directory;
  bool _matchingFolder = false, _busy = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final path = await widget.create(_directory, _name.text, _matchingFolder);
      if (mounted) Navigator.pop(context, path);
    } on ResourceCancelled {
      if (mounted) setState(() => _busy = false);
    } catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      setState(() {
        _busy = false;
        _error = error is ResourceFailure
            ? error.localize(Localizations.localeOf(context).toLanguageTag())
            : l10n.message(AppMessage.fileOperationFailedValue, {'p0': error});
      });
    }
  }

  Future<void> _choose() async {
    setState(() => _busy = true);
    try {
      final directory = await widget.chooseDirectory!(_directory);
      if (mounted && directory != null) {
        setState(() {
          _directory = directory;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(
            context,
          ).message(AppMessage.fileOperationFailedValue, {'p0': error}),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    String? preview;
    try {
      preview = NewDocumentService().target(
        _directory,
        _name.text,
        matchingFolder: _matchingFolder,
      );
    } on ResourceFailure {
      /* Validation is shown on submit. */
    }
    return PopScope(
      canPop: !_busy,
      child: AbsorbPointer(
        absorbing: _busy,
        child: MarkerDialog(
          key: const Key('new-document-panel'),
          width: 480,
          title: Text(l10n.newDocument),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.message(AppMessage.documentName),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                key: const Key('new-document-name'),
                controller: _name,
                autofocus: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                style: TextStyle(fontSize: 13, color: colors.textPrimary),
                decoration: BoxDecoration(
                  color: colors.bgEditor,
                  border: Border.all(color: colors.separator),
                  borderRadius: BorderRadius.circular(7),
                ),
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  _matchingFolder = !_matchingFolder;
                  _error = null;
                }),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.message(AppMessage.createMatchingFolder),
                      ),
                    ),
                    CupertinoSwitch(
                      key: const Key('new-document-matching-folder'),
                      value: _matchingFolder,
                      onChanged: (value) => setState(() {
                        _matchingFolder = value;
                        _error = null;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.bgEditor,
                  border: Border.all(color: colors.separator),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.folder,
                          size: 15,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            l10n.message(AppMessage.location),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (widget.chooseDirectory != null)
                          Flexible(
                            fit: FlexFit.tight,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: CupertinoButton(
                                key: const Key('new-document-choose-directory'),
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 5,
                                ),
                                onPressed: _choose,
                                child: Text(
                                  l10n.message(AppMessage.reselectWorkspace),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textAccent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _directory,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Container(height: 1, color: colors.separator),
                    ),
                    Text(
                      l10n.message(AppMessage.preview),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview ?? p.join(_directory, '…'),
                      key: const Key('new-document-path'),
                      style: TextStyle(fontSize: 12, color: colors.textPrimary),
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    key: const Key('new-document-error'),
                    style: TextStyle(
                      color: CupertinoColors.systemRed.resolveFrom(context),
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            MarkerDialogButton(
              primary: true,
              onPressed: _submit,
              child: _busy
                  ? const CupertinoActivityIndicator()
                  : Text(l10n.message(AppMessage.createDocument)),
            ),
          ],
        ),
      ),
    );
  }
}
