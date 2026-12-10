import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, Tooltip;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_localizations.dart';
import '../mobile/mobile_cutout_area.dart';
import '../providers/editor_provider.dart';
import '../providers/sidebar_provider.dart';
import '../providers/sidebar_layout_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';
import 'marker_toolbar_button.dart';

/// Sidebar chrome and panel routing, independent of the home State.
class WorkbenchSidebar extends ConsumerWidget {
  const WorkbenchSidebar({
    super.key,
    required this.mobile,
    required this.files,
    required this.resources,
    required this.outline,
    required this.onToggle,
    required this.onSettings,
    required this.onSectionSelected,
  });
  final bool mobile;
  final Widget files, resources, outline;
  final VoidCallback onToggle, onSettings;
  final ValueChanged<SidebarSection> onSectionSelected;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<MarkerColors>()!;
    final l10n = AppLocalizations.of(context);
    final expanded = ref.watch(sidebarExpandedProvider);
    final section = ref.watch(sidebarSectionProvider);
    final enabled = ref.watch(
      editorProvider.select((s) => !s.busy && !s.restoring),
    );
    Widget sectionButton(
      SidebarSection target,
      IconData icon,
      String label,
      MarkerColors colors,
    ) => MarkerToolbarButton(
      key: ValueKey('sidebar-section-${target.name}'),
      label: label,
      selected: section == target,
      onPressed: enabled
          ? () {
              ref.read(sidebarSectionProvider.notifier).select(target);
              onSectionSelected(target);
            }
          : null,
      child: Icon(icon),
    );
    return Container(
      key: const Key('document-sidebar'),
      width:
          (expanded
              ? (mobile
                    ? 160.0
                    : ref.watch(themeProvider.select((s) => s.sidebarWidth)))
              : (mobile ? 48.0 : 56.0)) +
          (mobile ? MobileCutoutArea.controlsOf(context).left : 0),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(color: c.bgSidebar),
      child: Column(
        children: [
          Container(
            height: MarkerStyle.toolbarHeight,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.separatorSoft)),
            ),
            padding: EdgeInsets.only(
              left: mobile ? MobileCutoutArea.controlsOf(context).left : 0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: l10n.toggleSidebar,
                    child: CupertinoButton(
                      key: const Key('sidebar-files-toggle'),
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      onPressed: !enabled ? null : onToggle,
                      child: SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 34,
                              child: Icon(
                                CupertinoIcons.sidebar_left,
                                size: 16,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (expanded) ...[
                  sectionButton(
                    SidebarSection.resources,
                    CupertinoIcons.photo_on_rectangle,
                    l10n.documentResources,
                    c,
                  ),
                  sectionButton(
                    SidebarSection.files,
                    CupertinoIcons.folder,
                    l10n.files,
                    c,
                  ),
                  sectionButton(
                    SidebarSection.outline,
                    CupertinoIcons.list_bullet,
                    l10n.message(AppMessage.documentOutline),
                    c,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: mobile ? MobileCutoutArea.insetsOf(context).left : 0,
              ),
              child: expanded && section == SidebarSection.outline
                  ? outline
                  : expanded && section == SidebarSection.resources
                  ? resources
                  : files,
            ),
          ),
          CupertinoButton(
            key: const Key('sidebar-settings'),
            minimumSize: const Size(44, 24),
            padding: EdgeInsets.only(
              left:
                  12 + (mobile ? MobileCutoutArea.controlsOf(context).left : 0),
              right: 12,
            ),
            alignment: Alignment.centerLeft,
            onPressed: onSettings,
            child: Row(
              children: [
                Icon(CupertinoIcons.gear, size: 18, color: c.textSecondary),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.settings,
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
