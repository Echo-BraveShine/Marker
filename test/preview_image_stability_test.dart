import 'dart:async';
import 'dart:io';
import 'package:marker/src/widgets/stable_preview_image.dart';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';
import 'package:marker/src/widgets/resource_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> launch(WidgetTester tester, String text) async {
  SharedPreferences.setMockInitialValues({
    'workspaceV1': jsonEncode({
      'documents': [
        {
          'id': 'stable',
          'text': text,
          'saved': text,
          'path': null,
          'lastEdited': 1,
        },
      ],
      'activeId': 'stable',
    }),
  });
  await tester.binding.setSurfaceSize(const Size(1200, 800));
  final container = ProviderContainer(
    overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    container.dispose();
    await tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MarkerApp()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'decoded image dimensions survive remount while provider is pending',
    (tester) async {
      const id = 'geometry-cache-remount';
      final pending = Completer<ImageProvider>();
      final bytes = File('assets/branding/marker-light.png').readAsBytesSync();
      Widget frame(Future<ImageProvider> Function() provider) => CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 200,
            child: StablePreviewImage(
              identity: id,
              provider: provider,
              builder: (placeholder) => KeyedSubtree(
                key: const Key('image-geometry'),
                child: placeholder,
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(frame(() => pending.future));
      expect(
        tester.getSize(find.byKey(const Key('image-geometry'))).height,
        closeTo(112.5, .1),
      );
      pending.complete(MemoryImage(bytes));
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (tester.getSize(find.byKey(const Key('image-geometry'))).height <
              190 &&
          DateTime.now().isBefore(deadline)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(
        tester.getSize(find.byKey(const Key('image-geometry'))).height,
        closeTo(200, .1),
      );
      await tester.pumpWidget(const SizedBox());
      final next = Completer<ImageProvider>();
      await tester.pumpWidget(frame(() => next.future));
      expect(
        tester.getSize(find.byKey(const Key('image-geometry'))).height,
        closeTo(200, .1),
      );
      await tester.pumpWidget(const SizedBox());
      next.complete(MemoryImage(bytes));
      await tester.pump();
    },
  );

  testWidgets(
    'unchanged repeated images retain state through edits and inserted blocks',
    (tester) async {
      const image = '![demo](https://example.invalid/stable.png)';
      await launch(tester, 'Intro\n\n$image $image\n\nTail');
      final finder = find.byType(ResourceNetworkImage);
      expect(finder, findsNWidgets(2));
      final before = [
        for (final element in finder.evaluate())
          tester.state(find.byElementPredicate((e) => identical(e, element))),
      ];
      final controller = tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!;
      controller.text =
          'Intro edited\n\nA newly inserted paragraph.\n\n$image $image\n\nTail';
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      final after = [
        for (final element in finder.evaluate())
          tester.state(find.byElementPredicate((e) => identical(e, element))),
      ];
      for (var i = 0; i < before.length; i++) {
        expect(identical(before[i], after[i]), isTrue);
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'editing above the viewport preserves the visible preview paragraph',
    (tester) async {
      final source = List.generate(
        100,
        (i) => 'Paragraph $i has stable content for reading.',
      ).join('\n\n');
      await launch(tester, source);
      final markdown = tester.widget<AnchoredMarkdown>(
        find.byKey(const Key('preview')),
      );
      final preview = markdown.controller!;
      final anchor = markdown.anchors.keys[50];
      final offset = markdown.anchors.positions(preview)[50].offset;
      preview.jumpTo(offset + 4);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.byKey(anchor)).dy;
      final controller = tester
          .widget<CupertinoTextField>(find.byKey(const Key('editor')))
          .controller!;
      controller.text = source.replaceFirst(
        'Paragraph 0 has stable content for reading.',
        List.filled(15, 'Expanded introductory content.').join(' '),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(anchor)).dy, closeTo(before, 1));
      expect(tester.takeException(), isNull);
    },
  );
}
