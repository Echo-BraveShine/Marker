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
import 'package:marker/src/providers/theme_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';

const guideZh = r'''# 把想法，写成清晰的文档

> 从第一行灵感，到最后一次分享。

## 一个安静的写作空间

**Marker** 将编辑与预览放在一起，让你专注于文字本身。
记录灵感、整理知识，也让技术表达变得清晰。

### 今天的小计划

- [x] 整理项目思路
- [x] 写下值得保留的灵感
- [ ] 把文档分享给伙伴

## 让内容井然有序

| 内容 | 表达方式 | 状态 |
| :--- | :--- | :--- |
| 项目说明 | 标题与列表 | 已整理 |
| 学习笔记 | 公式与表格 | 进行中 |
| 技术分享 | 代码与链接 | 待分享 |

### 用公式说明一个想法

$$
E = mc^2 \qquad f(x) = \int_0^x t^2\,dt
$$

### 从一段代码开始

```dart
final ideas = ['记录', '整理', '分享'];
for (final idea in ideas) {
  print('让 $idea 变得简单');
}
```

---

**好内容，从专注开始。**
''';
const guideEn = r'''# Turn ideas into clear documents

> From the first spark to the final share.

## A quieter place to write

**Marker** brings writing and preview together, so you can focus on the words.
Capture a thought, organise your knowledge, and explain something beautifully.

### A little plan for today

- [x] Outline the project
- [x] Capture an idea worth keeping
- [ ] Share the document with a friend

## Give your ideas structure

| Content | Expression | Status |
| :--- | :--- | :--- |
| Project guide | Headings and lists | Ready |
| Study notes | Equations and tables | In progress |
| Technical writing | Code and links | Next up |

### Explain an idea with an equation

$$
E = mc^2 \qquad f(x) = \int_0^x t^2\,dt
$$

### Start with a little code

```dart
final ideas = ['capture', 'organise', 'share'];
for (final idea in ideas) {
  print('Make $idea feel effortless');
}
```

---

**Good writing begins with focus.**
''';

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
      final localizedDocuments =
          jsonDecode(
                File(
                  'scripts/marketing/screenshot_documents.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      for (final language in localizedDocuments.keys) {
        if (Platform.environment['MARKER_SCREENSHOT_NEW_ONLY'] == '1' &&
            ['zh-CN', 'en-US'].contains(language)) {
          continue;
        }
        final text = language == 'zh-CN'
            ? guideZh
            : language == 'en-US'
            ? guideEn
            : localizedDocuments[language] as String;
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
            debugPrint('CAPTURE ${profile.$1} $language $scene: init');
            final names = language == 'zh-CN'
                ? ['写作指南.md', '项目计划.md', '灵感笔记.md']
                : ['Writing guide.md', 'Project plan.md', 'Ideas.md'];
            final documents = <Map<String, Object>>[];
            await tester.runAsync(() async {
              for (var i = 0; i < names.length; i++) {
                final file = File(
                  '$destination/source-documents/$language/${names[i]}',
                );
                await file.parent.create(recursive: true);
                await file.writeAsString(text);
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
              'workspaceV1': jsonEncode({
                'documents': documents,
                'activeId': 'doc-0',
              }),
            });
            final container = ProviderContainer(
              overrides: [
                mermaidPreviewEnabledProvider.overrideWithValue(false),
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
                .read(editorProvider.notifier)
                .update((s) => s.copyWith(mode: scene == '03-preview' ? 2 : 1));
            FocusManager.instance.primaryFocus?.unfocus();
            await tester.pumpAndSettle();
            await tester.pump(const Duration(seconds: 6));
            await tester.pumpAndSettle();
            if (scene == '03-preview') {
              await tester.drag(
                find.byKey(const Key('preview')),
                const Offset(0, -420),
              );
              await tester.pumpAndSettle();
            }
            if (scene == '04-export') {
              await tester.tap(find.byIcon(CupertinoIcons.square_arrow_up));
              await tester.pumpAndSettle();
            }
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
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
