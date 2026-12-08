import 'dart:async';
import '../l10n/message_catalog.dart';

/// Bounded downloads and a total deadline, with no abandoned worker futures.
/// Identical resolved URLs share one image load, even when used many times.
Future<List<String>> embedExportImages(
  List<String> sources, {
  required String Function(String) resolve,
  required Future<String> Function(String, Duration) load,
  int concurrency = 4,
  Duration timeout = const Duration(seconds: 60),
  int maxEmbeddedCharacters = 128 * 1024 * 1024,
}) async {
  if (concurrency < 1) throw ArgumentError.value(concurrency, 'concurrency');
  final resolved = sources.map(resolve).toList();
  final counts = <String, int>{};
  for (final source in resolved) {
    counts.update(source, (count) => count + 1, ifAbsent: () => 1);
  }
  final unique = counts.keys.toList();
  final images = <String, String>{};
  final watch = Stopwatch()..start();
  var next = 0, length = 0;
  var failed = false;
  Future<void> worker() async {
    while (!failed && next < unique.length) {
      final source = unique[next++];
      try {
        final remaining = timeout - watch.elapsed;
        if (remaining <= Duration.zero) {
          throw TimeoutException('Export images timed out', timeout);
        }
        final image = await load(source, remaining);
        if (watch.elapsed >= timeout) {
          throw TimeoutException('Export images timed out', timeout);
        }
        length += image.length * counts[source]!;
        if (length > maxEmbeddedCharacters) {
          throw LocalizedMessageError(AppMessage.embeddedImagesTooLarge);
        }
        images[source] = image;
      } catch (_) {
        failed = true;
        rethrow;
      }
    }
  }

  // Future.wait waits for all active workers before propagating an error.
  await Future.wait(
    List.generate(
      unique.length < concurrency ? unique.length : concurrency,
      (_) => worker(),
    ),
  );
  return resolved.map((source) => images[source]!).toList();
}
