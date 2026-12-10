import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_provider.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/widgets/mermaid_diagram.dart';

void main() {
  final destination = Platform.environment['MARKER_STORE_SCREENSHOTS'];
  testWidgets(
    'render actual application screens for store artwork',
    (tester) async {
      final previousShadows = debugDisableShadows;
      debugDisableShadows = false;
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final font in manifest) {
        final loader = FontLoader(font['family'] as String);
        for (final asset in font['fonts'] as List) {
          loader.addFont(rootBundle.load(asset['asset'] as String));
        }
        await loader.load();
      }
      // Test engines use Ahem for unavailable system fonts. Load the project's
      // OFL fallback under those aliases so captures contain real glyphs.
      for (final family in [
        'Segoe UI',
        'Cascadia Code',
        'Consolas',
        '.SF Pro Text',
        'Menlo',
        'SF Mono',
        'New York',
        'PingFang SC',
        'Roboto',
        'Ahem',
      ]) {
        final loader = FontLoader(family);
        loader.addFont(rootBundle.load('assets/fonts/NotoSansSC.ttf'));
        loader.addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'));
        await loader.load();
      }
      final profiles = [
        ('windows', TargetPlatform.windows, const Size(1280, 720), 3.0),
        ('macos', TargetPlatform.macOS, const Size(1440, 900), 2.0),
        ('linux', TargetPlatform.linux, const Size(1280, 720), 2.0),
        ('ios-iphone', TargetPlatform.iOS, const Size(874, 402), 3.0),
        ('ios-ipad', TargetPlatform.iOS, const Size(1376, 1032), 2.0),
        ('android-phone', TargetPlatform.android, const Size(960, 540), 2.0),
        ('android-tablet', TargetPlatform.android, const Size(1280, 720), 2.0),
      ];
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        mobileWindow = false;
        desktopWindow = false;
        tester.view.resetDevicePixelRatio();
        tester.binding.setSurfaceSize(null);
      });
      tester.view.devicePixelRatio = 1;
      final assets = Directory(
        'store-listings/_screenshots-source/visual-assets',
      ).absolute;
      final localizedDocuments =
          jsonDecode(File('${assets.path}/scenes.json').readAsStringSync())
              as Map<String, dynamic>;
      final diagrams =
          jsonDecode(File('${assets.path}/diagrams.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final language in localizedDocuments.keys) {
        final selectedLanguage =
            Platform.environment['MARKER_SCREENSHOT_LANGUAGE'];
        if (selectedLanguage != null && language != selectedLanguage) continue;
        for (final profile in profiles) {
          if (Platform.environment['MARKER_SCREENSHOT_PROFILE'] != null &&
              profile.$1 != Platform.environment['MARKER_SCREENSHOT_PROFILE']) {
            continue;
          }
          debugDefaultTargetPlatformOverride = profile.$2;
          mobileWindow = [
            TargetPlatform.iOS,
            TargetPlatform.android,
          ].contains(profile.$2);
          desktopWindow =
              false; // No invented native title bar in rendered captures.
          await tester.binding.setSurfaceSize(profile.$3);
          for (final scene in [
            '01-writing',
            '02-dark',
            '03-preview',
            '04-export',
          ]) {
            final selectedScene =
                Platform.environment['MARKER_SCREENSHOT_SCENE'];
            if (selectedScene != null && selectedScene != scene) continue;
            final text = (localizedDocuments[language] as Map)[scene] as String;
            debugPrint('CAPTURE ${profile.$1} $language $scene: init');
            final names = [
              for (final key in ['01-writing', '02-dark', '03-preview'])
                '${((localizedDocuments[language] as Map)[key] as String).split('\n').first.substring(2)}.md',
            ];
            final documents = <Map<String, Object>>[];
            await tester.runAsync(() async {
              for (var i = 0; i < names.length; i++) {
                final file = File(
                  '$destination/source-documents/$language/${names[i]}',
                );
                await file.parent.create(recursive: true);
                await file.writeAsString(text);
                await File(
                  '${assets.path}/landscape.png',
                ).copy('${file.parent.path}/landscape.png');
                documents.add({
                  'id': 'doc-$i',
                  'path': file.absolute.path,
                  'text': text,
                  'saved': text,
                  'lastEdited': 3 - i,
                });
              }
            });
            SharedPreferences.setMockInitialValues({
              'localeTag': language,
              'themeMode': scene == '02-dark' ? 'dark' : 'light',
              'editorHighlightEnabled': true,
              'sidebarExpanded': !mobileWindow,
              'workspaceV1': jsonEncode({
                'documents': documents,
                'activeId': 'doc-0',
              }),
            });
            final container = ProviderContainer(
              overrides: [
                mermaidRenderProvider.overrideWithValue(
                  MermaidRenderer(
                    renderBackend: (source, dark) async {
                      final name = diagrams['${source.trim()}|$dark'];
                      if (name == null) {
                        throw StateError('Missing actual Mermaid snapshot');
                      }
                      return File('${assets.path}/$name').readAsBytesSync();
                    },
                  ),
                ),
              ],
            );
            await tester.runAsync(
              () => container.read(themeProvider.notifier).init(),
            );
            final boundary = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundary,
                child: UncontrolledProviderScope(
                  container: container,
                  child: const MarkerApp(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            for (
              var wait = 0;
              wait < 100 && container.read(editorProvider).restoring;
              wait++
            ) {
              await tester.runAsync(() async {
                await Future<void>.delayed(const Duration(milliseconds: 20));
              });
              await tester.pumpAndSettle();
            }
            expect(container.read(editorProvider).restoring, isFalse);
            container
                .read(editorLayoutProvider.notifier)
                .update((s) => s.copyWith(mode: scene == '03-preview' ? 2 : 1));
            FocusManager.instance.primaryFocus?.unfocus();
            await tester.pumpAndSettle();
            await tester.pump(const Duration(seconds: 6));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 150)),
            );
            await tester.pumpAndSettle();
            await tester.pumpAndSettle();
            if (scene == '02-dark' && profile.$1 == 'ios-iphone') {
              await tester.drag(
                find.byKey(const Key('preview')),
                const Offset(0, -130),
              );
              await tester.pumpAndSettle();
            }
            if (scene == '04-export') {
              await tester.tap(find.byIcon(CupertinoIcons.square_arrow_up));
              await tester.pumpAndSettle();
            }
            expect(find.textContaining('Rendering failed'), findsNothing);
            expect(find.byType(CupertinoActivityIndicator), findsNothing);
            expect(tester.takeException(), isNull);
            debugPrint('CAPTURE ${profile.$1} $language $scene: paint');
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await render.toImage(pixelRatio: profile.$4);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                '$destination/raw/${profile.$1}/$language/$scene.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(data!.buffer.asUint8List());
              image.dispose();
            });
            debugPrint('CAPTURE ${profile.$1} $language $scene: saved');
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            container.dispose();
          }
        }
      }
      debugDefaultTargetPlatformOverride = null;
      debugDisableShadows = previousShadows;
    },
    skip: destination == null,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
