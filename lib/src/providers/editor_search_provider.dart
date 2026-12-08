import 'dart:async';
import 'dart:isolate';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/editor_search_engine.dart';
export '../widgets/editor_search_engine.dart';

/// Untrusted regular expressions run in a killable isolate, never on the UI thread.
final editorSearchResultsProvider = FutureProvider.autoDispose
    .family<List<EditorSearchHit>, EditorSearchRequest>((ref, request) async {
      if (request.query.isEmpty) return const [];
      if (!request.regex) return searchEditor(request);
      final port = ReceivePort();
      final result = Completer<List<EditorSearchHit>>();
      unawaited(
        result.future.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
      Isolate? worker;
      Timer? timeout;
      void stop() {
        worker?.kill(priority: Isolate.immediate);
        timeout?.cancel();
        port.close();
      }

      ref.onDispose(() {
        stop();
        if (!result.isCompleted) result.complete(const []);
      });
      port.listen((value) {
        if (result.isCompleted) return;
        if (value is String) {
          result.completeError(FormatException(value));
        } else if (value is Map) {
          result.completeError(StateError('Search could not finish'));
        } else {
          result.complete((value as List).cast<EditorSearchHit>());
        }
      });
      try {
        worker = await Isolate.spawn(_searchWorker, (port.sendPort, request));
        if (!ref.mounted) {
          stop();
          return const [];
        }
        timeout = Timer(const Duration(seconds: 2), () {
          stop();
          if (!result.isCompleted) {
            result.completeError(
              TimeoutException('Search exceeded its time budget'),
            );
          }
        });
        return await result.future;
      } finally {
        stop();
      }
    }, retry: (_, _) => null);

void _searchWorker((SendPort, EditorSearchRequest) input) {
  try {
    input.$1.send(searchEditor(input.$2));
  } catch (error) {
    input.$1.send(
      error is FormatException ? error.toString() : {'complex': true},
    );
  }
}
