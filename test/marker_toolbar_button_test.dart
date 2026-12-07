import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_toolbar_button.dart';
import 'package:marker/src/widgets/marker_dialog.dart';

void main() {
  testWidgets(
    'toolbar edges activate and keyboard access survives disabled state',
    (tester) async {
      var taps = 0;
      Future<void> show({bool enabled = true}) => tester.pumpWidget(
        MaterialApp(
          theme: MarkerAppTheme().light(),
          home: Center(
            child: MarkerToolbarButton(
              label: '操作',
              onPressed: enabled ? () => taps++ : null,
              child: const Icon(CupertinoIcons.folder),
            ),
          ),
        ),
      );
      await show();
      final rect = tester.getRect(find.byType(MarkerToolbarButton));
      await tester.tapAt(rect.topCenter + const Offset(0, 2));
      await tester.pumpAndSettle();
      expect(
        taps,
        1,
        reason: 'The area above the compact icon must be clickable',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(taps, 2);
      await show(enabled: false);
      await tester.tapAt(rect.center);
      await tester.pumpAndSettle();
      expect(taps, 2);
    },
  );

  testWidgets('dark primary action uses contrasting text on cyan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MarkerAppTheme().dark(),
        home: Center(
          child: MarkerDialogButton(
            primary: true,
            onPressed: () {},
            child: const Text('保存'),
          ),
        ),
      ),
    );
    final context = tester.element(find.text('保存'));
    expect(
      DefaultTextStyle.of(context).style.color,
      Theme.of(context).colorScheme.onPrimary,
    );
  });
}
