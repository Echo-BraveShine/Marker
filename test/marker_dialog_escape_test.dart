import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_dialog.dart';

void main() {
  for (final protected in [false, true]) {
    testWidgets('Escape closes only the top dialog (protected: $protected)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MarkerAppTheme().light(),
          home: Builder(
            builder: (context) => CupertinoButton(
              child: const Text('Open'),
              onPressed: () => showMarkerDialog<void>(
                context: context,
                builder: (context) => MarkerDialog(
                  title: const Text('Outer'),
                  content: CupertinoButton(
                    child: const Text('Nested'),
                    onPressed: () => showMarkerDialog<void>(
                      context: context,
                      builder: (_) => PopScope(
                        canPop: !protected,
                        child: const MarkerDialog(
                          title: Text('Inner'),
                          content: CupertinoTextField(autofocus: true),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nested'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Inner'), protected ? findsOneWidget : findsNothing);
      if (!protected) {
        expect(find.text('Outer'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Outer'), findsNothing);
        expect(find.text('Open'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
