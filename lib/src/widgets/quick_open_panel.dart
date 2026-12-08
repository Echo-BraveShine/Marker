import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../folders/quick_open_provider.dart';
import '../l10n/app_localizations.dart';
import '../theme/marker_colors.dart';
import 'marker_dialog.dart';
import 'marker_panel_state.dart';

class QuickOpenPanel extends ConsumerStatefulWidget {
  const QuickOpenPanel({
    super.key,
    required this.documents,
    required this.root,
  });
  final List<QuickOpenEntry> documents;
  final String? root;
  @override
  ConsumerState<QuickOpenPanel> createState() => _QuickOpenPanelState();
}

class _QuickOpenPanelState extends ConsumerState<QuickOpenPanel> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final root = widget.root;
    final documents = widget.documents;
    final extent = 16 + 32 * MediaQuery.textScalerOf(context).scale(1);
    ref.listen(quickOpenQueryProvider, (_, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final top = next.selected * extent;
        final bottom = top + extent;
        if (top < _scroll.offset ||
            bottom > _scroll.offset + _scroll.position.viewportDimension) {
          _scroll.jumpTo(
            (top < _scroll.offset
                    ? top
                    : bottom - _scroll.position.viewportDimension)
                .clamp(0, _scroll.position.maxScrollExtent),
          );
        }
      });
    });
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MarkerColors>()!;
    final index = ref.watch(quickOpenIndexProvider(root));
    final query = ref.watch(quickOpenQueryProvider);
    final found = filterQuickDocuments([
      ...documents,
      for (final path in index.asData?.value.paths ?? <String>[])
        (name: p.basename(path), path: path, id: null),
    ], query.text);
    final selected = found.isEmpty
        ? 0
        : query.selected.clamp(0, found.length - 1);
    void move(int delta) {
      if (found.isNotEmpty) {
        ref
            .read(quickOpenQueryProvider.notifier)
            .select((selected + delta) % found.length);
      }
    }

    void open() {
      if (found.isNotEmpty) Navigator.of(context).pop(found[selected]);
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-1),
      },
      child: MarkerDialog(
        title: Text(l10n.message(AppMessage.quickOpenDocument)),
        width: 560,
        height: 420,
        scrollable: false,
        content: Column(
          children: [
            CupertinoTextField(
              key: const Key('quick-open-query'),
              autofocus: true,
              placeholder: l10n.message(AppMessage.quickOpenDocument),
              onChanged: ref.read(quickOpenQueryProvider.notifier).query,
              onSubmitted: (_) => open(),
              prefix: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(CupertinoIcons.search, size: 16),
              ),
              style: TextStyle(fontSize: 13, color: colors.textPrimary),
            ),
            const SizedBox(height: 8),
            if (index.isLoading) const CupertinoActivityIndicator(radius: 7),
            if (index.hasError)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.message(AppMessage.checkCannotRead),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    onPressed: () =>
                        ref.invalidate(quickOpenIndexProvider(root)),
                    child: Text(l10n.message(AppMessage.retry)),
                  ),
                ],
              ),
            Expanded(
              child: found.isEmpty
                  ? MarkerPanelState(
                      label: l10n.message(AppMessage.noMatchingDocuments),
                      icon: CupertinoIcons.doc_text_search,
                    )
                  : ListView.builder(
                      controller: _scroll,
                      itemExtent: extent,
                      itemCount: found.length,
                      itemBuilder: (context, i) => CupertinoButton(
                        key: ValueKey(
                          'quick-document-${found[i].path ?? found[i].id}',
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(context).pop(found[i]),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected == i ? colors.bgSelected : null,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.doc_text,
                                size: 16,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      found[i].name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.2,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    if (found[i].path != null)
                                      Text(
                                        root != null &&
                                                p.isWithin(root, found[i].path!)
                                            ? p.relative(
                                                found[i].path!,
                                                from: root,
                                              )
                                            : found[i].path!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          height: 1.2,
                                          color: colors.textTertiary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            if (index.asData?.value.limited == true || found.length == 100)
              Text(
                l10n.message(AppMessage.refineDocumentSearch),
                style: TextStyle(fontSize: 11, color: colors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}
