import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/checks/check_panel.dart';
import 'package:marker/src/checks/document_check.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_dialog.dart';

Future<void> waitForCheck(WidgetTester tester, Finder finder) async {
  await tester.pump();
  final watch = Stopwatch()..start();
  while ((finder.evaluate().isEmpty ||
          find.byType(CupertinoActivityIndicator).evaluate().isNotEmpty) &&
      watch.elapsed < const Duration(seconds: 15)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
  expect(finder, findsOneWidget);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'check panel detects stale results, rechecks, locates source and closes with Escape',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(568, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var source = '[text][missing]';
      CheckIssue? selected;
      var repairs = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: MarkerAppTheme().light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
              DefaultCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) => CupertinoButton(
                child: const Text('Open'),
                onPressed: () async {
                  selected = await showMarkerDialog<CheckIssue>(
                    context: context,
                    builder: (_) => DocumentCheckPanel(
                      request: () => CheckRequest(
                        documents: [
                          CheckDocument('draft', 'Untitled.md', source, null),
                        ],
                      ),
                      onRepair: (_) async {
                        repairs++;
                        return false;
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await waitForCheck(
        tester,
        find.byKey(const ValueKey('document-check-issue-0')),
      );
      expect(
        find.textContaining('Reference definition is missing'),
        findsOneWidget,
      );
      source = 'prefix\n[text][missing]';
      ProviderScope.containerOf(
        tester.element(find.byType(DocumentCheckPanel)),
        listen: false,
      ).read(editorProvider.notifier).setMarkdown(source);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-check-stale')), findsOneWidget);
      await tester.tap(find.text('Check again'));
      await waitForCheck(
        tester,
        find.byKey(const ValueKey('document-check-issue-0')),
      );
      expect(find.byKey(const Key('document-check-stale')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('document-check-issue-0')));
      await tester.pumpAndSettle();
      expect(selected!.start, 7);
      expect(
        selected!.document.text.substring(selected!.start, selected!.end),
        '[text][missing]',
      );
      source = '# Valid\n[link](#valid)';
      await tester.tap(find.text('Open'));
      await waitForCheck(tester, find.text('No issues found'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('document-check-panel')), findsNothing);
      expect(repairs, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
