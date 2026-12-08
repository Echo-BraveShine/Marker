import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/export/export_image_batch.dart';
import 'package:marker/src/l10n/message_catalog.dart';

void main() {
  test(
    'bounded parallel loads preserve source order and deduplicate resolved URLs',
    () async {
      var active = 0, peak = 0, calls = 0;
      final result = await embedExportImages(
        ['one', 'two', 'one-alias', 'three', 'four'],
        resolve: (source) => source == 'one-alias' ? 'one' : source,
        concurrency: 2,
        load: (source, remaining) async {
          calls++;
          active++;
          if (active > peak) peak = active;
          await Future<void>.delayed(const Duration(milliseconds: 1));
          active--;
          return 'data:$source';
        },
      );
      expect(result, [
        'data:one',
        'data:two',
        'data:one',
        'data:three',
        'data:four',
      ]);
      expect(calls, 4);
      expect(peak, 2);
      expect(active, 0);
    },
  );
  test(
    'failed batches drain active workers and start no further downloads',
    () async {
      var active = 0;
      final sources = <String>[];
      await expectLater(
        embedExportImages(
          ['bad', 'slow', 'unused'],
          resolve: (s) => s,
          concurrency: 2,
          load: (source, remaining) async {
            sources.add(source);
            active++;
            try {
              if (source == 'bad') throw StateError('missing');
              await Future<void>.delayed(const Duration(milliseconds: 5));
              return 'image';
            } finally {
              active--;
            }
          },
        ),
        throwsStateError,
      );
      expect(active, 0);
      expect(sources, isNot(contains('unused')));
    },
  );
  test(
    'total deadline and repeated-image output budget are enforced',
    () async {
      await expectLater(
        embedExportImages(
          ['a'],
          resolve: (s) => s,
          timeout: Duration.zero,
          load: (_, _) async => 'unused',
        ),
        throwsA(isA<TimeoutException>()),
      );
      await expectLater(
        embedExportImages(
          ['a', 'a'],
          resolve: (s) => s,
          maxEmbeddedCharacters: 5,
          load: (_, _) async => '123',
        ),
        throwsA(isA<LocalizedMessageError>()),
      );
    },
  );
}
