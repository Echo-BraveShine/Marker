import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/providers/autosave_provider.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_save_status.dart';
import 'package:marker/src/widgets/settings_option_row.dart';
import 'package:marker/src/widgets/marker_panel_state.dart';

void main() {
  testWidgets('narrow settings keeps long labels and controls accessible', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MarkerAppTheme().light(),
        home: Center(
          child: SizedBox(
            width: 270,
            child: SettingsOptionRow(
              leading: const Icon(CupertinoIcons.globe),
              title: 'Sprache und regionale Einstellungen',
              control: SizedBox(
                width: 224,
                child: CupertinoButton(
                  onPressed: () => taps++,
                  child: const Text('Deutsch'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Deutsch')).top,
      greaterThan(
        tester.getRect(find.text('Sprache und regionale Einstellungen')).bottom,
      ),
    );
    await tester.tap(find.text('Deutsch'));
    expect(taps, 1);
  });
  testWidgets(
    'save conflict has a visible action without increasing footer height',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MarkerAppTheme().dark(),
          home: Center(
            child: SizedBox(
              height: 24,
              width: 180,
              child: MarkerSaveStatus(
                label: 'File changed · resolve',
                status: SaveStatus.conflict,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );
      expect(
        find.byIcon(CupertinoIcons.exclamationmark_circle),
        findsOneWidget,
      );
      await tester.tap(find.text('File changed · resolve'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'empty pane wraps instructions and exposes retry in a narrow sidebar',
    (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MarkerAppTheme().light(),
          home: Center(
            child: SizedBox(
              width: 160,
              height: 170,
              child: MarkerPanelState(
                label: 'Cannot read images in this workspace',
                actionLabel: 'Retry',
                onAction: () => retries++,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
