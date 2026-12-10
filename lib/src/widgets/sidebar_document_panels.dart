import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_localizations.dart';
import '../outline/document_outline.dart';
import '../outline/outline_sidebar.dart';
import '../providers/editor_provider.dart';
import '../providers/workspace_provider.dart';
import '../resources/resource_service.dart';
import '../resources/resource_sidebar.dart';
import '../theme/marker_colors.dart';

class SidebarOutlinePane extends ConsumerWidget {
  const SidebarOutlinePane({
    super.key,
    required this.mobile,
    required this.editor,
    required this.onSelect,
  });
  final bool mobile;
  final TextEditingController editor;
  final ValueChanged<OutlineHeading> onSelect;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final headings = ref.watch(documentOutlineProvider);
    final offset = ref.watch(outlineViewportOffsetProvider);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: editor,
      builder: (context, value, _) => OutlineSidebar(
        headings: headings,
        offset:
            offset ??
            (value.selection.isValid ? value.selection.extentOffset : 0),
        colors: colors,
        mobile: mobile,
        onSelect: onSelect,
      ),
    );
  }
}

class SidebarResourcesPane extends ConsumerWidget {
  const SidebarResourcesPane({
    super.key,
    required this.mobile,
    required this.editor,
    required this.onImport,
    required this.onMenu,
    required this.onItem,
    required this.onItemAt,
    required this.onMenuAt,
    required this.onLocate,
    required this.onPreview,
  });
  final bool mobile;
  final TextEditingController editor;
  final VoidCallback onImport, onMenu;
  final ValueChanged<ResourceItem> onItem, onLocate, onPreview;
  final void Function(ResourceItem, Offset) onItemAt;
  final ValueChanged<Offset> onMenuAt;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(editorProvider.select((s) => s.path));
    final id = ref.watch(workspaceProvider.select((s) => s.activeId));
    final zh = AppLocalizations.of(context).locale.languageCode == 'zh';
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: editor,
      builder: (context, value, _) => ResourceSidebar(
        mobile: mobile,
        text: value.text,
        path: path,
        zh: zh,
        scrollId: id,
        onImport: onImport,
        onMenu: onMenu,
        onItem: onItem,
        onItemAt: onItemAt,
        onMenuAt: onMenuAt,
        onLocate: onLocate,
        onPreview: onPreview,
      ),
    );
  }
}
