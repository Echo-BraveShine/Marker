import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../folders/folder_provider.dart';
import '../folders/folder_sidebar.dart';
import '../l10n/app_localizations.dart';
import '../providers/editor_provider.dart';
import '../providers/sidebar_layout_provider.dart';
import '../providers/workspace_provider.dart';
import 'app_shortcuts.dart';
import 'marker_document_search_entry.dart';
import 'opened_documents_list.dart';

/// Owns files/list/tree presentation. Opening and managing files are callbacks.
class SidebarFilesPanel extends ConsumerWidget {
  const SidebarFilesPanel({
    super.key,
    required this.mobile,
    required this.documentsScroll,
    required this.onSelect,
    required this.onActivate,
    required this.onDocumentMenu,
    required this.onError,
    required this.onQuickOpen,
    required this.onBack,
    required this.onOpenEntry,
    required this.onManageEntry,
  });
  final bool mobile;
  final ScrollController documentsScroll;
  final Future<void> Function(String) onSelect;
  final ValueChanged<String> onActivate, onOpenEntry;
  final void Function(OpenDocument, Offset) onDocumentMenu;
  final ValueChanged<Object> onError;
  final VoidCallback onQuickOpen, onBack;
  final void Function(String, bool, Offset) onManageEntry;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expanded = ref.watch(sidebarExpandedProvider);
    final documents = OpenedDocumentsList(
      mobile: mobile,
      expanded: expanded,
      controller: documentsScroll,
      onSelect: onSelect,
      onActivate: onActivate,
      onMenu: onDocumentMenu,
      onError: onError,
    );
    if (!expanded) return documents;
    final l10n = AppLocalizations.of(context);
    final root = ref.watch(folderRootProvider).asData?.value;
    final tree = root != null && ref.watch(folderTreeVisibleProvider);
    final enabled = ref.watch(
      editorProvider.select((s) => !s.busy && !s.restoring),
    );
    final path = ref.watch(editorProvider.select((s) => s.path));
    return Column(
      key: const Key('sidebar-files-panel'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: MarkerDocumentSearchEntry(
            key: const Key('quick-open-documents'),
            label: l10n.message(AppMessage.quickOpenDocument),
            shortcut: appShortcuts
                .firstWhere((s) => s.id == 'quickOpen')
                .display(defaultTargetPlatform),
            mobile: mobile,
            onPressed: enabled ? onQuickOpen : null,
          ),
        ),
        Expanded(
          child: tree
              ? FolderSidebar(
                  mobile: mobile,
                  activePath: path,
                  onBack: () {
                    if (!ref.read(editorProvider).busy) onBack();
                  },
                  onManage: onManageEntry,
                  onOpen: onOpenEntry,
                )
              : documents,
        ),
      ],
    );
  }
}
