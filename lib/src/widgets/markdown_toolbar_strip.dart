import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import '../l10n/app_localizations.dart';
import '../theme/marker_colors.dart';
import '../theme/marker_style.dart';
import 'markdown_commands.dart';
import 'marker_toolbar_button.dart';

/// Stateless syntax layout: fills available width without owning editor state.
class MarkdownToolbarStrip extends StatelessWidget {
  const MarkdownToolbarStrip({
    super.key,
    required this.enabled,
    required this.onCommand,
    required this.onChooseTextColor,
    required this.onEquations,
    required this.onMermaid,
    this.trailing,
  });
  final bool enabled;
  final Widget? trailing;
  final ValueChanged<MarkdownCommand> onCommand;
  final VoidCallback onChooseTextColor, onEquations, onMermaid;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<MarkerColors>()!;
    final l10n = AppLocalizations.of(context);
    MarkdownCommand commandByLabel(String label) => markdownCommandGroups.values
        .expand((items) => items)
        .firstWhere((command) => command.label == label);
    Widget syntaxControl(
      Widget icon,
      String label,
      VoidCallback action, {
      Key? key,
    }) => MarkerToolbarButton(
      key: key,
      label: label,
      width: double.infinity,
      onPressed: enabled ? action : null,
      child: icon,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final controls = <Widget>[
          for (final label in ['H1', 'H2', 'H3'])
            syntaxControl(
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              label,
              () => onCommand(commandByLabel(label)),
            ),
          for (final entry in <(String, IconData)>[
            ('粗体', CupertinoIcons.bold),
            ('斜体', CupertinoIcons.italic),
            ('删除线', CupertinoIcons.strikethrough),
            ('链接', CupertinoIcons.link),
            ('图片', CupertinoIcons.photo),
            ('无序列表', CupertinoIcons.list_bullet),
            ('有序列表', CupertinoIcons.list_number),
            ('任务列表', CupertinoIcons.checkmark_square),
            ('引用', CupertinoIcons.quote_bubble),
            ('行内代码', CupertinoIcons.chevron_left_slash_chevron_right),
            ('代码块', CupertinoIcons.doc_text),
            ('表格', CupertinoIcons.table),
            ('分隔线', CupertinoIcons.minus),
          ])
            syntaxControl(
              Icon(entry.$2, size: 16, color: c.textSecondary),
              commandByLabel(entry.$1).labelFor(l10n.languageTag),
              () => onCommand(commandByLabel(entry.$1)),
            ),
          syntaxControl(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.textformat,
                  size: 15,
                  color: c.textSecondary,
                ),
                const SizedBox(height: 2),
                Container(
                  width: 14,
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: const LinearGradient(
                      colors: [
                        CupertinoColors.systemRed,
                        CupertinoColors.systemYellow,
                        CupertinoColors.systemGreen,
                        CupertinoColors.systemBlue,
                      ],
                    ),
                  ),
                ),
              ],
            ),
            l10n.textColor,
            onChooseTextColor,
            key: const Key('text-color-toolbar'),
          ),
          syntaxControl(
            Icon(CupertinoIcons.function, size: 16, color: c.textSecondary),
            l10n.equationTemplates,
            onEquations,
          ),
          syntaxControl(
            Icon(CupertinoIcons.flowchart, size: 16, color: c.textSecondary),
            l10n.message(AppMessage.mermaidTemplates),
            onMermaid,
          ),
        ];
        const represented = {
          'H1',
          'H2',
          'H3',
          '粗体',
          '斜体',
          '删除线',
          '链接',
          '图片',
          '无序列表',
          '有序列表',
          '任务列表',
          '引用',
          '行内代码',
          '代码块',
          '表格',
          '分隔线',
          '文字颜色',
          '行内公式',
          '块公式',
          'Mermaid',
        };
        const labels = {
          'Setext H1': 'S1',
          'Setext H2': 'S2',
          '粗斜体': 'BI',
          '换行': '↵',
          '段落': '¶',
          '转义': '\\',
          '已完成': '✓',
          '嵌套列表': '嵌套',
          '嵌套引用': '双引',
          '缩进代码': '缩进',
          '引用式链接': '引用链',
          '自动链接': '自动',
          '邮件': '@',
          '脚注': '[^]',
        };
        for (final command
            in markdownCommandGroups.values
                .expand((items) => items)
                .where((command) => !represented.contains(command.label))) {
          controls.add(
            syntaxControl(
              Text(
                l10n.languageTag == 'zh-Hans'
                    ? labels[command.label] ?? command.label
                    : command.labelFor(l10n.languageTag),
                maxLines: 1,
                overflow: TextOverflow.fade,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
              command.labelFor(l10n.languageTag),
              () => onCommand(command),
            ),
          );
        }
        final priority = [
          0,
          1,
          3,
          4,
          16,
          5,
          17,
          18,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
          13,
          14,
          15,
          2,
          for (var i = 19; i < controls.length; i++) i,
        ];
        final available =
            constraints.maxWidth -
            (trailing == null ? 0 : MarkerStyle.toolbarButtonWidth);
        final count = (available / MarkerStyle.syntaxButtonWidth).floor().clamp(
          0,
          controls.length,
        );
        return Row(
          key: const Key('markdown-toolbar-syntax'),
          children: [
            for (final index in priority.take(count))
              SizedBox(
                width: MarkerStyle.syntaxButtonWidth,
                child: controls[index],
              ),
            ?trailing,
            const Spacer(),
          ],
        );
      },
    );
  }
}
