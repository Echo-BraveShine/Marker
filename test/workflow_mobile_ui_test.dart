import 'dart:convert';
import 'package:flutter/cupertino.dart' show CupertinoTextField;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/main.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/providers/workflow_preferences.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/resources/image_settings_panel.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/export/export_options_panel.dart';
import 'package:marker/src/export/export_style.dart';
import 'package:marker/src/export/document_exporter.dart';

void main() {
  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.iOS,
    TargetPlatform.android,
  ]) {
    testWidgets('writing mode preserves document and prior layout on $platform', (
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
      if (mobileWindow) {
        tester.view.devicePixelRatio = 1;
        tester.view.viewPadding = const FakeViewPadding(left: 50);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetDevicePixelRatio);
      }
      SharedPreferences.setMockInitialValues({
        'localeTag': 'en',
        'workspaceV1': jsonEncode({
          'documents': [
            {
              'id': 'writing',
              'text': '# Hello\n\nWorld',
              'saved': '# Hello\n\nWorld',
              'lastEdited': 0,
            },
          ],
          'activeId': 'writing',
        }),
      });
      final container = ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      await tester.runAsync(() async {
        await container.read(themeProvider.notifier).init();
        await container.read(workflowPreferencesProvider.notifier).ready;
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      await tester.pumpAndSettle();
      final before = container.read(editorProvider);
      final beforeLayout = container.read(editorLayoutProvider);
      await tester.tap(find.byTooltip('Writing mode'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-sidebar')), findsNothing);
      expect(find.byKey(const Key('preview')), findsNothing);
      if (mobileWindow) {
        expect(
          tester.getTopLeft(find.byKey(const Key('editor'))).dx,
          greaterThanOrEqualTo(50),
        );
      }
      await tester.tap(find.byKey(const Key('paragraph-focus')));
      await tester.tap(find.byKey(const Key('typewriter-scroll')));
      await tester.pumpAndSettle();
      expect(
        container.read(workflowPreferencesProvider).paragraphFocus,
        isTrue,
      );
      expect(container.read(workflowPreferencesProvider).typewriter, isTrue);
      expect(container.read(editorProvider).markdown, before.markdown);
      await tester.enterText(
        find.byKey(const Key('editor')),
        '${before.markdown}\n\n${List.generate(100, (i) => 'Line $i').join('\n')}',
      );
      await tester.pump(const Duration(milliseconds: 650));
      final field = tester.widget<CupertinoTextField>(
        find.byKey(const Key('editor')),
      );
      final cursor = field.controller!.text.indexOf('Line 50');
      field.controller!.selection = TextSelection.collapsed(offset: cursor);
      await tester.pumpAndSettle();
      final editable = tester
          .state<EditableTextState>(
            find.descendant(
              of: find.byKey(const Key('editor')),
              matching: find.byType(EditableText),
            ),
          )
          .renderEditable;
      final caret = editable.getLocalRectForCaret(TextPosition(offset: cursor));
      expect(caret.top, greaterThan(editable.size.height * .2));
      expect(caret.top, lessThan(editable.size.height * .65));

      await tester.tap(find.byKey(const Key('exit-writing-mode')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-sidebar')), findsOneWidget);
      expect(container.read(editorLayoutProvider).mode, beforeLayout.mode);
      tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .undoController!
          .undo();
      await tester.pumpAndSettle();
      expect(container.read(editorProvider).markdown, before.markdown);
      await tester.sendKeyEvent(LogicalKeyboardKey.f9);
      await tester.pumpAndSettle();
      expect(container.read(workflowPreferencesProvider).writing, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(container.read(workflowPreferencesProvider).writing, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      container.dispose();
      mobileWindow = false;
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    });
  }
  testWidgets('image and export settings fit a short landscape screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(780, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final theme = MarkerAppTheme().light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: const Locale('en'),
        localizationsDelegates: const [AppLocalizations.delegate],
        home: const ImageSettingsPanel(
          initial: WorkflowPreferences(),
          forImage: true,
          canOptimize: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final container = ProviderContainer();
    await tester.runAsync(
      () => container.read(workflowPreferencesProvider.notifier).ready,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme,
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate],
          home: const ExportOptionsPanel(zh: false, mobile: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    expect(
      container.read(documentExportOptionsProvider).style,
      ExportStyle.compact,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
