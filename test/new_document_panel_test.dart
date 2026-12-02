import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/folders/new_document_panel.dart';
import 'package:marker/src/folders/new_document_service.dart';
import 'package:marker/src/l10n/app_localizations.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_dialog.dart';
import 'package:path/path.dart' as p;

void main() {
  for (final createFolder in [false, true]) {
    testWidgets(
      'new form previews and creates ${createFolder ? "a matching folder" : "a plain file"}',
      (tester) async {
        final root = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('marker-new-form-'),
        ))!;
        addTearDown(() => root.delete(recursive: true));
        await tester.binding.setSurfaceSize(const Size(1000, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        String? created;
        await tester.pumpWidget(
          MaterialApp(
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
                  created = await showMarkerDialog<String>(
                    context: context,
                    builder: (_) => NewDocumentPanel(
                      directory: root.path,
                      name: 'Untitled.md',
                      chooseDirectory: (current) async => current,
                      create: (parent, name, folder) => NewDocumentService()
                          .create(parent, name, matchingFolder: folder),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(
          tester
              .getSize(find.byKey(const Key('new-document-choose-directory')))
              .height,
          lessThan(40),
        );
        expect(
          tester
              .widget<CupertinoSwitch>(
                find.byKey(const Key('new-document-matching-folder')),
              )
              .value,
          isFalse,
        );
        await tester.enterText(
          find.byKey(const Key('new-document-name')),
          '中文.md',
        );
        if (createFolder) {
          await tester.tap(
            find.byKey(const Key('new-document-matching-folder')),
          );
        }
        await tester.pumpAndSettle();
        final expected = createFolder
            ? p.join(root.path, '中文', '中文.md')
            : p.join(root.path, '中文.md');
        expect(
          tester.widget<Text>(find.byKey(const Key('new-document-path'))).data,
          expected,
        );
        await tester.runAsync(() async {
          if (createFolder) {
            await Directory(p.join(root.path, '中文')).create();
          } else {
            await File(expected).writeAsString('existing content');
          }
          await tester.tap(find.text('Create'));
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('new-document-error')), findsOneWidget);
        expect(
          tester
              .widget<CupertinoTextField>(
                find.byKey(const Key('new-document-name')),
              )
              .controller!
              .text,
          '中文.md',
        );
        await tester.runAsync(() async {
          if (createFolder) {
            expect(
              await Directory(p.join(root.path, '中文')).list().isEmpty,
              isTrue,
            );
            await Directory(p.join(root.path, '中文')).delete();
          } else {
            expect(await File(expected).readAsString(), 'existing content');
            await File(expected).delete();
          }
        });
        // Closing after toggling must create nothing, and reopening resets the option.
        await tester.tap(find.byKey(const Key('new-document-name')));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(await tester.runAsync(() => root.list().isEmpty), isTrue);
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<CupertinoSwitch>(
                find.byKey(const Key('new-document-matching-folder')),
              )
              .value,
          isFalse,
        );
        await tester.enterText(
          find.byKey(const Key('new-document-name')),
          '中文.md',
        );
        if (createFolder) {
          await tester.tap(
            find.byKey(const Key('new-document-matching-folder')),
          );
        }
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(find.text('Create'));
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pumpAndSettle();
        expect(created, expected);
        expect(await tester.runAsync(() => File(expected).exists()), isTrue);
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
}
