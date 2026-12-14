import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show MaterialApp;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_dialog.dart';
import 'package:marker/src/widgets/mermaid_image_actions.dart';

void main() {
  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
  );
  Future<void> launch(
    WidgetTester tester,
    Future<void> Function(Uint8List) save, {
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mermaidImageSaveProvider.overrideWithValue(save)],
        child: MaterialApp(
          theme: dark ? MarkerAppTheme().dark() : MarkerAppTheme().light(),
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Center(
            child: MermaidImageActions(
              bytes: bytes,
              child: const SizedBox(width: 200, height: 120),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> rightClick(WidgetTester tester) async {
    await tester.tap(
      find.byType(MermaidImageActions),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'tap opens a zoomable preview and Escape closes it without saving',
    (tester) async {
      var saves = 0;
      await launch(tester, (_) async {
        saves++;
      });
      await tester.tap(find.byType(MermaidImageActions));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(MarkerDialog), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(MarkerDialog), findsNothing);
      expect(saves, 0);
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      'right-click saves exact displayed PNG in ${dark ? 'dark' : 'light'}',
      (tester) async {
        Uint8List? saved;
        await launch(tester, (data) async {
          saved = data;
        }, dark: dark);
        await rightClick(tester);
        expect(find.text('Save PNG'), findsOneWidget);
        expect(saved, isNull);
        await tester.tap(find.text('Save PNG'));
        await tester.pumpAndSettle();
        expect(saved, same(bytes));
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );
  }
  testWidgets(
    'mobile long press opens the same save action',
    (tester) async {
      var saves = 0;
      await launch(tester, (_) async {
        saves++;
      });
      await tester.longPress(find.byType(MermaidImageActions));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save PNG'));
      await tester.pumpAndSettle();
      expect(saves, 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
  testWidgets('dismissing the menu never opens a save panel', (tester) async {
    var saves = 0;
    await launch(tester, (_) async {
      saves++;
    });
    await rightClick(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.text('Save PNG'), findsNothing);
  });
  testWidgets('save errors use the shared dialog and allow retry', (
    tester,
  ) async {
    var saves = 0;
    await launch(tester, (_) async {
      saves++;
      throw StateError('denied');
    });
    await rightClick(tester);
    await tester.tap(find.text('Save PNG'));
    await tester.pumpAndSettle();
    expect(find.byType(MarkerDialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await rightClick(tester);
    await tester.tap(find.text('Save PNG'));
    await tester.pumpAndSettle();
    expect(saves, 2);
  });
}
