import 'package:flutter/cupertino.dart';
import '../theme/marker_colors.dart';
import '../l10n/app_localizations.dart';
import 'document_outline.dart';

class OutlineSidebar extends StatefulWidget {
  const OutlineSidebar({
    super.key,
    required this.headings,
    required this.offset,
    required this.colors,
    required this.mobile,
    required this.onSelect,
  });
  final List<OutlineHeading> headings;
  final int offset;
  final MarkerColors colors;
  final bool mobile;
  final ValueChanged<OutlineHeading> onSelect;
  @override
  State<OutlineSidebar> createState() => _OutlineSidebarState();
}

class _OutlineSidebarState extends State<OutlineSidebar> {
  final _scroll = ScrollController();
  static const _rowHeight = 48.0;
  int get activeIndex {
    var index = 0;
    for (var i = 0; i < widget.headings.length; i++) {
      if (widget.headings[i].offset > widget.offset) break;
      index = i;
    }
    return index;
  }

  void _revealActive() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients || widget.headings.isEmpty) return;
    final start = activeIndex * _rowHeight, end = start + _rowHeight;
    final top = _scroll.offset,
        bottom = top + _scroll.position.viewportDimension;
    final target = start < top
        ? start
        : end > bottom
        ? end - _scroll.position.viewportDimension
        : top;
    if ((target - top).abs() > 1) {
      _scroll.animateTo(
        target.clamp(0, _scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
      );
    }
  });
  @override
  void initState() {
    super.initState();
    _revealActive();
  }

  @override
  void didUpdateWidget(OutlineSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.offset != widget.offset ||
        oldWidget.headings != widget.headings) {
      _revealActive();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(Localizations.localeOf(context));
    final headings = widget.headings, colors = widget.colors;
    final mobile = widget.mobile;
    if (headings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            l10n.message(AppMessage.noHeadings),
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
        ),
      );
    }
    final active = headings[activeIndex];
    return ListView.builder(
      key: const Key('document-outline'),
      controller: _scroll,
      itemExtent: _rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      itemCount: headings.length,
      itemBuilder: (context, index) {
        final heading = headings[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: heading == active ? colors.bgSelected : null,
              borderRadius: BorderRadius.circular(7),
            ),
            child: CupertinoButton(
              key: ValueKey('outline-heading-$index'),
              padding: EdgeInsets.fromLTRB(
                8 + (heading.level - 1) * 8.0,
                8,
                8,
                8,
              ),
              minimumSize: Size(0, mobile ? 44 : 32),
              alignment: Alignment.centerLeft,
              onPressed: () => widget.onSelect(heading),
              child: Text(
                heading.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.15,
                  color: heading == active
                      ? colors.textAccent
                      : colors.textPrimary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
