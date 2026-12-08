import 'dart:collection';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/markdown_scroll_anchors.dart';
import 'package:marker/src/widgets/markdown_scroll_map.dart';

void main() {
  test('scroll ticks reuse mapping without revisiting document blocks', () {
    final preview = _ObservedList<({int line, double offset})>(
      List.generate(10000, (i) => (line: i, offset: i * 30.0)),
    );
    final editor = List.generate(10000, (i) => i * 20.0);
    final map = MarkdownScrollMap();
    double lookup(bool forward, double offset, double end) => map.map(
      fromEditor: forward,
      offset: offset,
      preview: preview,
      editor: editor,
      editorExtent: 200000,
      previewExtent: end,
    );
    expect(lookup(true, 1000, 300000), 1500);
    final reads = preview.reads;
    for (var i = 0; i < 100; i++) {
      expect(
        lookup(i.isEven, 1000, 300000),
        closeTo(i.isEven ? 1500 : 2000 / 3, .001),
      );
    }
    expect(preview.reads, reads);
    lookup(true, 1000, 310000);
    expect(preview.reads, greaterThan(reads));
  });
  test(
    'binary interpolation matches linear semantics across long uneven blocks',
    () {
      final points = List.generate(
        10000,
        (i) => (source: i * 3.0, target: i * 7.0),
      );
      for (var i = -1; i <= 30001; i += 7) {
        expect(
          interpolateScroll(i.toDouble(), points),
          closeTo(i.clamp(0, 29997) * 7 / 3, .001),
        );
      }
      expect(interpolateScroll(8, []), 8);
      expect(interpolateScroll(8, [(source: 4, target: 6)]), 6);
    },
  );
  test(
    'mapping follows geometry changes, extents and both scroll directions',
    () {
      final map = MarkdownScrollMap();
      final editor = [0.0, 100.0, 200.0];
      double lookup(
        bool forward,
        double offset,
        double diagram,
        double extent,
      ) => map.map(
        fromEditor: forward,
        offset: offset,
        preview: [
          (line: 0, offset: 0),
          (line: 3, offset: 100),
          (line: 9, offset: diagram),
        ],
        editor: editor,
        editorExtent: 500,
        previewExtent: extent,
      );
      expect(lookup(true, 200, 900, 1200), 900);
      expect(lookup(false, 900, 900, 1200), 200);
      expect(lookup(true, 150, 500, 800), 300);
      expect(lookup(true, 500, 500, 800), 800);
      expect(lookup(false, 800, 500, 800), 500);
    },
  );
}

class _ObservedList<T> extends ListBase<T> {
  _ObservedList(this.values);
  final List<T> values;
  int reads = 0;
  @override
  int get length => values.length;
  @override
  set length(int value) => throw UnsupportedError('immutable');
  @override
  T operator [](int index) {
    reads++;
    return values[index];
  }

  @override
  void operator []=(int index, T value) => throw UnsupportedError('immutable');
}
