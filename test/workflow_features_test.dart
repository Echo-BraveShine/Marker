import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:marker/src/resources/image_optimizer.dart';
import 'package:marker/src/resources/image_presentation.dart';
import 'package:marker/src/export/document_html.dart';
import 'package:marker/src/export/export_style.dart';
import 'package:marker/src/export/document_exporter.dart';
import 'package:marker/src/providers/workflow_preferences.dart';
import 'package:marker/src/widgets/markdown_editing_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'image worker resizes proportionally and retains transparent pixels',
    () async {
      final input = image.Image(width: 2000, height: 1000, numChannels: 4);
      image.fill(input, color: image.ColorRgba8(20, 80, 160, 120));
      final result = await optimizeImage(image.encodePng(input), maxSide: 1024);
      final decoded = image.decodeImage(result.bytes)!;
      expect((decoded.width, decoded.height), (1024, 512));
      expect(result.extension, 'png');
      expect(decoded.getPixel(0, 0).a, 120);
    },
  );
  test('opaque photos use JPEG with bounded longest edge', () async {
    final input = image.Image(width: 800, height: 1600, numChannels: 3);
    image.fill(input, color: image.ColorRgb8(50, 100, 150));
    final result = await optimizeImage(
      image.encodeJpg(input),
      maxSide: 640,
      quality: 75,
    );
    final decoded = image.decodeImage(result.bytes)!;
    expect((decoded.width, decoded.height), (320, 640));
    expect(result.extension, 'jpg');
  });
  test('animated images are not silently flattened', () async {
    final input = image.Image(width: 16, height: 16, numChannels: 3);
    input.addFrame(image.Image(width: 16, height: 16, numChannels: 3));
    expect(() => optimizeImage(image.encodeGif(input)), throwsFormatException);
  });
  test(
    'image width metadata preserves titles and is shared by HTML export',
    () {
      final title = imageWidthTitle('A photo', 640);
      expect(imageDisplayWidth(title), 640);
      expect(imageWidthTitle(title, null), 'A photo');
      final markup = parseExportMarkup('![photo](image.png "$title")');
      expect(markup.body, contains('width="640"'));
      expect(markup.body, contains('max-width:100%'));
      expect(imageDisplayWidth('[marker-width=999999]'), isNull);
      expect(() => imageWidthTitle(null, -1), throwsArgumentError);
    },
  );
  test(
    'preferences and export styles survive restart without restoring writing session',
    () async {
      SharedPreferences.setMockInitialValues({});
      var container = ProviderContainer();
      var controller = container.read(workflowPreferencesProvider.notifier);
      await controller.ready;
      await controller.update(
        (s) => s.copyWith(
          writing: true,
          typewriter: true,
          paragraphFocus: true,
          compressImports: true,
          imageQuality: 70,
          maxImageSide: 1024,
          exportStyle: ExportStyle.reading,
        ),
      );
      container.dispose();
      container = ProviderContainer();
      controller = container.read(workflowPreferencesProvider.notifier);
      await controller.ready;
      final restored = container.read(workflowPreferencesProvider);
      expect(restored.writing, isFalse);
      expect(restored.typewriter, isTrue);
      expect(restored.paragraphFocus, isTrue);
      expect(restored.compressImports, isTrue);
      expect(restored.maxImageSide, 1024);
      expect(restored.imageQuality, 70);
      expect(
        container.read(documentExportOptionsProvider).style,
        ExportStyle.reading,
      );
      await container
          .read(documentExportOptionsProvider.notifier)
          .update((s) => s.copyWith(style: ExportStyle.compact));
      expect(
        container.read(workflowPreferencesProvider).exportStyle,
        ExportStyle.compact,
      );
      container.dispose();
    },
  );
  test(
    'all print styles use shared font metrics without changing A4 page geometry',
    () {
      expect(ExportStyle.standard.css, isEmpty);
      expect(ExportStyle.reading.css, contains('font-size:13.0pt'));
      expect(ExportStyle.compact.css, contains('line-height:1.45'));
      for (final preset in ExportStyle.values) {
        expect(preset.css, isNot(contains('@page')));
      }
    },
  );
  test(
    'HTML uses the selected print preset after the default print rules',
    () async {
      final builder = ExportHtmlBuilder(
        loadAsset: (key) async =>
            ByteData.sublistView(Uint8List.fromList(utf8.encode('fixture'))),
      );
      final html = await builder.build(
        source: '# Example\n\nA paragraph',
        title: 'Test',
        style: ExportStyle.reading,
      );
      expect(html, contains('font-size:13.0pt'));
      expect(
        html.indexOf('font-size:13.0pt'),
        greaterThan(html.indexOf('@page{size:A4')),
      );
    },
  );
  testWidgets('paragraph focus preserves text, search and composing range', (
    tester,
  ) async {
    final controller =
        MarkdownEditingController(text: 'first\n\nsecond\n\nthird')
          ..paragraphFocus = true
          ..searchQuery = 'second';
    controller.value = TextEditingValue(
      text: controller.text,
      selection: const TextSelection.collapsed(offset: 8),
      composing: const TextRange(start: 7, end: 13),
    );
    final before = controller.value;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            final span = controller.buildTextSpan(
              context: context,
              style: const TextStyle(color: Colors.black),
              withComposing: true,
            );
            expect(span.toPlainText(), controller.text);
            expect(controller.value, before);
            final focused = span.children!.whereType<TextSpan>().firstWhere(
              (s) => s.text == 'second',
            );
            expect(focused.style!.decoration, TextDecoration.underline);
            expect(focused.style!.backgroundColor, isNotNull);
            expect(
              span.children!.whereType<TextSpan>().first.style!.color!.a,
              lessThan(.5),
            );
            return const SizedBox();
          },
        ),
      ),
    );
    controller.dispose();
  });
}
