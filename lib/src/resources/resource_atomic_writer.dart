import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_models.dart';

final _expectation = Object();

/// Serializes writes per target and validates the expected disk content at publication.
class ResourceAtomicWriter {
  final _documentWrites = <String, Future<void>>{};
  String _writeKey(File file) {
    final path = p.normalize(file.absolute.path);
    return Platform.isWindows ? path.toLowerCase() : path;
  }

  Future<void> withExpectation(
    File target,
    String expected,
    Future<void> Function() write,
  ) => runZoned(
    write,
    zoneValues: {_expectation: (path: _writeKey(target), text: expected)},
  );

  Future<void> atomicWrite(File target, String text) {
    final key = _writeKey(target);
    final previous = _documentWrites[key] ?? Future<void>.value();
    final result = previous.then((_) => _write(target, text));
    late final Future<void> settled;
    void release() {
      if (identical(_documentWrites[key], settled)) _documentWrites.remove(key);
    }

    // A failed save must not poison the next queued attempt.
    settled = result.then<void>(
      (_) => release(),
      onError: (Object _, StackTrace _) => release(),
    );
    _documentWrites[key] = settled;
    return result;
  }

  String _token() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
  Future<void> _write(File target, String text) async {
    if (await FileSystemEntity.type(target.path, followLinks: false) ==
        FileSystemEntityType.link) {
      throw const ResourceFailure.localized(
        AppMessage.cannotOverwriteASymbolicLink2,
      );
    }
    final temporary = File('${target.path}.marker-${_token()}.tmp');
    try {
      await temporary.create(exclusive: true);
      await temporary.writeAsString(text, flush: true);
      // The expectation belongs to this async operation, not a mutable shared map.
      final expectation =
          Zone.current[_expectation] as ({String path, String text})?;
      final expected = expectation?.path == _writeKey(target)
          ? expectation?.text
          : null;
      if (await FileSystemEntity.type(target.path, followLinks: false) ==
          FileSystemEntityType.link) {
        throw const ResourceFailure.localized(
          AppMessage.cannotOverwriteASymbolicLink2,
        );
      }
      if (expected != null) {
        final current = await target.readAsString();
        if (current != expected && current != text) throw ResourceConflict();
      }
      await temporary.rename(target.path);
    } finally {
      try {
        if (await temporary.exists()) await temporary.delete();
      } on FileSystemException {
        // Cleanup must not hide the original save failure or report a saved file as failed.
      }
    }
  }
}
