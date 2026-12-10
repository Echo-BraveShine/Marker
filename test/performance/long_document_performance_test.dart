import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/main.dart';
import 'package:marker/src/providers/editor_layout_provider.dart';
import 'package:marker/src/widgets/markdown_extensions.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Opt in: flutter test --dart-define=MARKER_PERFORMANCE=true <this file>.
// Debug CPU wall time is comparative evidence, not a device frame-rate promise.
void main() {
  test(
    'long-document anchor lookup benchmark',
    () {
      final points = List.generate(
        10000,
        (i) => (source: i * 20.0, target: i * 35.0),
      );
      var checksum = 0.0;
      final watch = Stopwatch()..start();
      for (var i = 0; i < 10000; i++) {
        checksum += interpolateScroll((i * 7919 % 9999) * 20.0, points);
      }
      watch.stop();
      // ignore: avoid_print
      print(
        'PERF lookup_10k_blocks_10k_queries_us=${watch.elapsedMicroseconds}',
      );
      expect(checksum, greaterThan(0));
    },
    skip: !const bool.fromEnvironment('MARKER_PERFORMANCE'),
  );

  testWidgets(
    'long-document input and preview benchmark',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      final container = ProviderContainer(
        overrides: [mermaidPreviewEnabledProvider.overrideWithValue(false)],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MarkerApp(),
        ),
      );
      await tester.pumpAndSettle();
      final control = container.read(editorLayoutProvider.notifier);
      for (final blocks in [200, 1000]) {
        final source = List.generate(
          blocks,
          (i) =>
              '## Section $i\n\nParagraph $i **bold** and *italic*, 中文写作 🌿.\n\n'
              '| A | B |\n| --- | --- |\n| $i | value |\n',
        ).join('\n');
        final field = tester.widget<CupertinoTextField>(
          find.byKey(const Key('editor')),
        );
        field.controller!.text = source;
        await tester.pumpAndSettle();
        final input = Stopwatch()..start();
        field.controller!.text = '$source\nOne more character';
        await tester.pump();
        input.stop();
        final preview = Stopwatch()..start();
        await tester.pump(const Duration(milliseconds: 250));
        preview.stop();
        final mode = Stopwatch()..start();
        control.update((s) => s.copyWith(mode: 2));
        await tester.pump();
        control.update((s) => s.copyWith(mode: 1));
        await tester.pump();
        mode.stop();
        // ignore: avoid_print
        print(
          'PERF sections=$blocks chars=${source.length} input_us=${input.elapsedMicroseconds} '
          'preview_us=${preview.elapsedMicroseconds} mode_roundtrip_us=${mode.elapsedMicroseconds}',
        );
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.binding.setSurfaceSize(null);
    },
    skip: !const bool.fromEnvironment('MARKER_PERFORMANCE'),
  );
}
