import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:path/path.dart' as p;
import '../l10n/app_localizations.dart';
import '../widgets/marker_dialog.dart';
import 'folder_provider.dart';

class FolderDestinationPanel extends StatefulWidget {
  const FolderDestinationPanel({
    super.key,
    required this.root,
    required this.source,
  });
  final String root, source;
  @override
  State<FolderDestinationPanel> createState() => _FolderDestinationPanelState();
}

class _FolderDestinationPanelState extends State<FolderDestinationPanel> {
  late String directory = widget.root;
  late Future<List<FileSystemEntity>> entries = readFolderEntries(directory);
  void navigate(String path) => setState(() {
    directory = path;
    entries = readFolderEntries(path);
  });
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MarkerDialog(
      width: 460,
      title: Text(l10n.message(AppMessage.chooseWorkspaceDestination)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (!p.equals(directory, widget.root))
                CupertinoButton(
                  key: const Key('folder-destination-up'),
                  minimumSize: const Size(36, 36),
                  padding: const EdgeInsets.all(8),
                  onPressed: () => navigate(p.dirname(directory)),
                  child: const Icon(CupertinoIcons.arrow_up, size: 16),
                ),
              Expanded(
                child: Text(
                  p.equals(directory, widget.root)
                      ? p.basename(directory)
                      : p.relative(directory, from: widget.root),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<FileSystemEntity>>(
            future: entries,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  l10n.message(
                    AppMessage
                        .theFileOrFolderIsMissingMovedOrNotDownloadedLocally,
                  ),
                );
              }
              if (!snapshot.hasData) return const CupertinoActivityIndicator();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in snapshot.data!)
                    if (entry is Directory &&
                        !p.equals(entry.path, widget.source) &&
                        !p.isWithin(widget.source, entry.path))
                      CupertinoButton(
                        key: ValueKey('folder-destination:${entry.path}'),
                        alignment: Alignment.centerLeft,
                        onPressed: () => navigate(entry.path),
                        child: Row(
                          children: [
                            const Icon(CupertinoIcons.folder, size: 17),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                p.basename(entry.path),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
      actions: [
        MarkerDialogButton(
          primary: true,
          onPressed: () => Navigator.pop(context, directory),
          child: Text(l10n.message(AppMessage.continueText)),
        ),
      ],
    );
  }
}
