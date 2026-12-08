import '../widgets/marker_panel_state.dart';
import '../widgets/marker_hover_surface.dart';
import 'dart:io';
import '../widgets/resource_network_image.dart';
import 'package:flutter/cupertino.dart';
export 'resource_text_dialog.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/marker_colors.dart';
import '../l10n/app_localizations.dart';
import 'resource_provider.dart';
import 'resource_service.dart';
import 'resource_occurrences.dart';
import 'image_presentation.dart';

class ResourceSidebar extends ConsumerWidget {
  const ResourceSidebar({
    super.key,
    required this.text,
    required this.path,
    required this.zh,
    required this.onImport,
    required this.onMenu,
    required this.onItem,
    this.mobile = false,
    this.onLocate,
    this.onPreview,
    this.onItemAt,
    this.onMenuAt,
    this.scrollId,
  });
  final String text;
  final String? path;
  final bool zh;
  final bool mobile;
  final VoidCallback onImport, onMenu;
  final void Function(ResourceItem) onItem;
  final void Function(ResourceItem)? onLocate, onPreview;
  final void Function(ResourceItem, Offset)? onItemAt;
  final void Function(Offset)? onMenuAt;
  final String? scrollId;
  Offset anchorOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox;
    return box.localToGlobal(Offset(0, box.size.height));
  }

  void itemMenu(ResourceItem item, Offset position) {
    if (onItemAt != null) {
      onItemAt!(item, position);
    } else {
      onItem(item);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<MarkerColors>()!;
    final work = ref.watch(resourceUiProvider);
    final data = ref.watch(
      resourceInventoryProvider((
        text: text,
        path: path,
        revision: work.revision,
      )),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        l10n.message(AppMessage.imageResources),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    if ((data.asData?.value.items.length ?? 0) > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${data.asData!.value.items.length}',
                        key: const Key('resource-count'),
                        style: TextStyle(fontSize: 11, color: c.textTertiary),
                      ),
                    ],
                  ],
                ),
              ),
              Builder(
                builder: (anchor) => MarkerHoverSurface(
                  onTap: work.busy ? null : () {},
                  child: CupertinoButton(
                    key: const Key('resource-menu'),
                    minimumSize: Size(mobile ? 44 : 30, mobile ? 44 : 30),
                    padding: EdgeInsets.zero,
                    onPressed: work.busy
                        ? null
                        : () {
                            if (onMenuAt != null) {
                              onMenuAt!(anchorOf(anchor));
                            } else {
                              onMenu();
                            }
                          },
                    child: Icon(
                      CupertinoIcons.ellipsis,
                      color: c.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (work.busy)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${work.operation}${work.total > 0 ? ' ${work.done}/${work.total}' : ''}',
                  style: TextStyle(fontSize: 11, color: c.textSecondary),
                ),
                CupertinoButton(
                  minimumSize: const Size(0, 28),
                  padding: EdgeInsets.zero,
                  onPressed: ref.read(resourceUiProvider.notifier).cancel,
                  child: Text(
                    l10n.stopRemainingWork,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: data.when(
            loading: () => const MarkerPanelState(label: '', loading: true),
            error: (_, _) => MarkerPanelState(
              label: l10n.cannotReadImages,
              icon: CupertinoIcons.exclamationmark_circle,
              actionLabel: l10n.message(AppMessage.retry),
              onAction: () => ref.invalidate(resourceInventoryProvider),
            ),
            data: (inventory) {
              final occurrences = resourceOccurrences(inventory, text);
              if (inventory.items.isEmpty) {
                return MarkerPanelState(
                  label: l10n.importOrPasteImages,
                  icon: CupertinoIcons.photo_on_rectangle,
                  actionKey: const Key('resource-import'),
                  actionLabel: l10n.message(AppMessage.addImage),
                  onAction: work.busy ? null : onImport,
                );
              }
              return ListView(
                key: PageStorageKey(
                  'resources-scroll:${scrollId ?? path ?? 'draft'}',
                ),
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
                children: [
                  if (inventory.unsupported.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        l10n.customSyntaxUnchanged,
                        style: TextStyle(fontSize: 11, color: c.textSecondary),
                      ),
                    ),
                  for (final status in [
                    ResourceAvailability.local,
                    ResourceAvailability.remote,
                    ResourceAvailability.missing,
                    ResourceAvailability.denied,
                    ResourceAvailability.unsupported,
                  ])
                    if (inventory.items.any(
                      (item) => item.availability == status,
                    )) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 5),
                        child: Text(
                          switch (status) {
                            ResourceAvailability.local => l10n.localImages,
                            ResourceAvailability.remote => l10n.webImages,
                            _ => l10n.needsAttention,
                          },
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      for (final item in occurrences.where(
                        (i) => i.availability == status,
                      ))
                        GestureDetector(
                          onSecondaryTapUp: work.busy
                              ? null
                              : (details) =>
                                    itemMenu(item, details.globalPosition),
                          onLongPressStart: mobile && !work.busy
                              ? (details) =>
                                    itemMenu(item, details.globalPosition)
                              : null,
                          child: CupertinoButton(
                            key: ValueKey('resource-${item.occurrenceKey}'),
                            padding: const EdgeInsets.all(7),
                            onPressed: work.busy
                                ? null
                                : () => (onLocate ?? onItem)(item),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: work.busy
                                      ? null
                                      : () => (onPreview ?? onItem)(item),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: SizedBox(
                                      width: 34,
                                      height: 34,
                                      child:
                                          item.availability ==
                                              ResourceAvailability.local
                                          ? Image.file(
                                              File(item.path!),
                                              key: ValueKey((
                                                item.path,
                                                work.revision,
                                              )),
                                              fit: BoxFit.cover,
                                              cacheWidth: 96,
                                              errorBuilder: (_, _, _) => Icon(
                                                CupertinoIcons.photo,
                                                color: c.textTertiary,
                                                size: 22,
                                              ),
                                            )
                                          : status ==
                                                ResourceAvailability.remote
                                          ? ResourceNetworkImage(
                                              key: ValueKey((
                                                item.source,
                                                work.revision,
                                              )),
                                              imageUrl: item.source,
                                              width: 34,
                                              height: 34,
                                              fit: BoxFit.cover,
                                              memCacheWidth: 96,
                                              placeholder: (_, _) =>
                                                  const CupertinoActivityIndicator(
                                                    animating: false,
                                                    radius: 7,
                                                  ),
                                              errorWidget: (_, _, _) => Icon(
                                                CupertinoIcons.photo,
                                                color: c.textTertiary,
                                                size: 22,
                                              ),
                                            )
                                          : Icon(
                                              status ==
                                                      ResourceAvailability
                                                          .remote
                                                  ? CupertinoIcons.link
                                                  : CupertinoIcons
                                                        .exclamationmark_triangle,
                                              color: c.textSecondary,
                                              size: 21,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (item.occurrences > 1)
                                        Text(
                                          '${item.occurrence}/${item.occurrences}${imageDisplayWidth(item.referenceTitle) == null ? '' : ' · ${imageDisplayWidth(item.referenceTitle)} px'}',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: c.textAccent,
                                          ),
                                        ),
                                      Text(
                                        item.alt.isEmpty
                                            ? Uri.tryParse(
                                                    item.source,
                                                  )?.pathSegments.lastOrNull ??
                                                  item.source
                                            : item.alt,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        item.availability ==
                                                ResourceAvailability.local
                                            ? '${(item.size / 1024).ceil()} KB${item.managed ? ' · ${l10n.managed}' : ''}'
                                            : item.availability ==
                                                  ResourceAvailability.remote
                                            ? l10n.linkedUrl
                                            : l10n.clickToRepair,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Builder(
                                  builder: (anchor) => CupertinoButton(
                                    key: ValueKey(
                                      'resource-more-${item.occurrenceKey}',
                                    ),
                                    padding: const EdgeInsets.only(left: 6),
                                    minimumSize: const Size(28, 34),
                                    onPressed: work.busy
                                        ? null
                                        : () =>
                                              itemMenu(item, anchorOf(anchor)),
                                    child: Icon(
                                      CupertinoIcons.ellipsis,
                                      size: 18,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
