import 'dart:convert';
import 'dart:io';
import 'package:marker/src/providers/autosave_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.iOS,
    TargetPlatform.android,
  ]) {
    testWidgets('outline navigates all three view modes on $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      mobileWindow = [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ].contains(platform);
      await tester.binding.setSurfaceSize(
        mobileWindow ? const Size(850, 390) : const Size(1100, 700),
      );
      const source = '# First\n\n## Second\n\nText';
      final root = Directory.systemTemp.createTempSync('marker-outline-ui-');
      final file = File('${root.path}/outline.md')..writeAsStringSync(source);
      SharedPreferences.setMockInitialValues({
        'workspaceV1': jsonEncode({
          'documents': [
            {
              'id': 'outline',
              'text': source,
              'saved': source,
              'path': file.path,
              'lastEdited': 0,
            },
          ],
          'activeId': 'outline',
        }),
        'localeTag': 'en',
      });
      final container = ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      await tester.runAsync(
        () => container.read(themeProvider.notifier).init(),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      for (
        var attempt = 0;
        attempt < 100 && container.read(editorProvider).restoring;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pumpAndSettle();
      }
      expect(container.read(editorProvider).restoring, isFalse);
      await tester.tap(find.byTooltip('Document outline'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-outline')), findsOneWidget);
      for (final mode in [0, 1, 2]) {
        container
            .read(editorLayoutProvider.notifier)
            .update((s) => s.copyWith(mode: mode));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('outline-heading-1')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(container.read(editorProvider).cursorLine, 3);
      }
      container
          .read(editorLayoutProvider.notifier)
          .update((s) => s.copyWith(mode: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('editor')), '# My edit');
      file.writeAsStringSync('# External edit');
      await tester.runAsync(
        () => container.read(autosaveProvider.notifier).refreshExternal(),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('external-conflict-notice')), findsOneWidget);
      await tester.tap(find.byKey(const Key('resolve-external-conflict')));
      for (
        var attempt = 0;
        attempt < 100 && find.text('Compare versions').evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('Compare versions'), findsOneWidget);
      expect(find.text('Your edits'), findsOneWidget);
      expect(find.text('Disk version'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('dialog-close')));
      await tester.pumpAndSettle();
      expect(file.readAsStringSync(), '# External edit');
      expect(find.byKey(const Key('external-conflict-notice')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      container.dispose();
      root.deleteSync(recursive: true);
      mobileWindow = false;
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    });
  }
}
