import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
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

  testWidgets(
    'hover stays compact inside the full hit area and wide text slots',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MarkerAppTheme().light(),
          home: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MarkerToolbarButton(
                  label: 'Workspace',
                  onPressed: () => taps++,
                  child: const Icon(CupertinoIcons.folder),
                ),
                SizedBox(
                  width: 200,
                  child: MarkerToolbarButton(
                    width: double.infinity,
                    label: 'Heading',
                    onPressed: () {},
                    child: const Text('H1', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final controls = find.byType(MarkerToolbarButton);
      final iconRect = tester.getRect(controls.first);
      final wells = find.descendant(
        of: controls.first,
        matching: find.byType(InkWell),
      );
      final well = tester.widget<InkWell>(wells);
      final visual = well.customBorder!
          .getOuterPath(Offset.zero & iconRect.size)
          .getBounds();
      expect(iconRect.size, const Size(34, 44));
      expect(visual.size, const Size(28, 28));
      expect(visual.center, (Offset.zero & iconRect.size).center);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(iconRect.topCenter + const Offset(0, 2));
      await tester.pumpAndSettle();
      await tester.tapAt(iconRect.topCenter + const Offset(0, 2));
      expect(taps, 1);
      final textWell = tester.widget<InkWell>(
        find.descendant(of: controls.last, matching: find.byType(InkWell)),
      );
      final textRect = tester.getRect(controls.last);
      final textVisual = textWell.customBorder!
          .getOuterPath(Offset.zero & textRect.size)
          .getBounds();
      expect(textVisual.height, 28);
      expect(textVisual.width, lessThan(100));
      expect(textVisual.width, greaterThanOrEqualTo(28));
      await mouse.removePointer();
      expect(tester.takeException(), isNull);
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
