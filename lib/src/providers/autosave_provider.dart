import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'editor_provider.dart';
import 'workspace_provider.dart';
import '../resources/resource_provider.dart';
import '../resources/resource_service.dart' show ResourceConflict;

enum SaveStatus { pending, saving, saved, failed, conflict, deleted }

final autosaveProvider =
    NotifierProvider<AutosaveController, Map<String, SaveStatus>>(
      AutosaveController.new,
    );

/// All disk writes use captured document identities and a serialized queue.
class AutosaveController extends Notifier<Map<String, SaveStatus>> {
  Timer? _debounce, _deadline;
  final _errors = <String, Object>{};
  Object? errorFor(String id) => _errors[id];
  final _conflicts = <String, ({String path, String disk})>{};
  ({String path, String disk})? conflictFor(String id) => _conflicts[id];
  void _conflict(String id, String path, String disk) {
    _conflicts[id] = (path: path, disk: disk);
    _status(id, SaveStatus.conflict);
  }

  Future<void> _queue = Future.value();
  @override
  Map<String, SaveStatus> build() {
    ref.onDispose(() {
      _debounce?.cancel();
      _deadline?.cancel();
    });
    ref.listen(workspaceProvider, (previous, next) {
      final ids = next.documents.map((d) => d.id).toSet();
      _conflicts.removeWhere((id, _) => !ids.contains(id));
      _errors.removeWhere((id, _) => !ids.contains(id));
      final statuses = {
        for (final entry in state.entries)
          if (ids.contains(entry.key)) entry.key: entry.value,
      };
      for (final doc in next.documents) {
        final old = previous?.documents
            .where((d) => d.id == doc.id)
            .firstOrNull;
        if (old != null && old.path != doc.path) {
          _conflicts.remove(doc.id);
          _errors.remove(doc.id);
          statuses[doc.id] = doc.dirty ? SaveStatus.pending : SaveStatus.saved;
        }
      }
      if (statuses.length != state.length ||
          statuses.entries.any((e) => state[e.key] != e.value)) {
        state = statuses;
      }
      if (next.documents.any(
        (d) =>
            d.path != null &&
            d.dirty &&
            previous?.documents
                    .where(
                      (old) =>
                          old.id == d.id &&
                          old.text == d.text &&
                          old.path == d.path,
                    )
                    .isEmpty !=
                false,
      )) {
        for (final d in next.documents.where(
          (d) => d.path != null && d.dirty,
        )) {
          if (state[d.id] != SaveStatus.conflict &&
              state[d.id] != SaveStatus.failed) {
            state = {...state, d.id: SaveStatus.pending};
          }
        }
        _debounce?.cancel();
        _debounce = Timer(
          const Duration(milliseconds: 800),
          () => unawaited(flush()),
        );
        _deadline ??= Timer(
          const Duration(seconds: 5),
          () => unawaited(flush()),
        );
      }
    });
    ref.listen(editorProvider.select((s) => s.busy), (previous, next) {
      if (previous == true && !next) unawaited(flush());
    });
    ref.listen(resourceUiProvider.select((s) => s.busy), (previous, next) {
      // A timer may have fired while resources owned the disk transaction.
      // Resume even when importing failed or was cancelled; edits still exist.
      if (previous == true && !next) unawaited(flush());
    });
    return {};
  }

  bool get _busy =>
      ref.read(editorProvider).busy || ref.read(resourceUiProvider).busy;
  void _status(String id, SaveStatus value) {
    if (ref.mounted) state = {...state, id: value};
  }

  Future<void> waitForIdle() => _queue;

  Future<void> flush({bool force = false}) {
    _debounce?.cancel();
    _deadline?.cancel();
    _deadline = null;
    _queue = _queue.catchError((Object _) {}).then((_) async {
      if (!ref.mounted ||
          (ref.read(resourceUiProvider).busy || (!force && _busy))) {
        return;
      }
      final ids = ref
          .read(workspaceProvider)
          .documents
          .where((d) => d.path != null && d.dirty)
          .map((d) => d.id)
          .toList();
      for (final id in ids) {
        if (!ref.mounted ||
            (ref.read(resourceUiProvider).busy || (!force && _busy))) {
          return;
        }
        if ([
          SaveStatus.conflict,
          SaveStatus.failed,
          SaveStatus.deleted,
        ].contains(state[id])) {
          continue;
        }
        await _writeDocument(id);
      }
    });
    return _queue;
  }

  Future<bool> saveDocument(
    String id, {
    bool overwrite = false,
    String? expectedDisk,
  }) {
    final result = _queue
        .catchError((Object _) {})
        .then(
          (_) => _writeDocument(
            id,
            overwrite: overwrite,
            expectedDisk: expectedDisk,
          ),
        );
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<bool> _writeDocument(
    String id, {
    bool overwrite = false,
    String? expectedDisk,
  }) async {
    final workspace = ref.read(workspaceProvider.notifier);
    final doc = ref
        .read(workspaceProvider)
        .documents
        .where((d) => d.id == id)
        .firstOrNull;
    if (doc == null || doc.path == null) return false;
    if (!doc.dirty && !overwrite) {
      _status(id, SaveStatus.saved);
      return true;
    }
    _errors.remove(id);
    _status(id, SaveStatus.saving);
    try {
      final file = File(doc.path!);
      final disk = await file.readAsString();
      if (!ref.mounted) return false;
      if ((!overwrite && disk != doc.saved && disk != doc.text) ||
          (overwrite && expectedDisk != null && expectedDisk != disk)) {
        _conflict(id, doc.path!, disk);
        return false;
      }
      final current = ref
          .read(workspaceProvider)
          .documents
          .where((d) => d.id == id)
          .firstOrNull;
      if (current == null || current.path != doc.path) return false;
      if (disk != doc.text) {
        await ref
            .read(resourceServiceProvider)
            .updateExistingDocument(file, doc.text, disk);
      }
      if (!ref.mounted) return false;
      _conflicts.remove(id);
      workspace.acknowledgeSaved(id, doc.path!, doc.text);
      final latest = ref
          .read(workspaceProvider)
          .documents
          .where((d) => d.id == id)
          .firstOrNull;
      _status(
        id,
        latest?.dirty == true ? SaveStatus.pending : SaveStatus.saved,
      );
      await workspace.persist();
      return true;
    } on ResourceConflict {
      _status(id, SaveStatus.conflict);
    } on FileSystemException catch (error) {
      _errors[id] = error;
      _status(
        id,
        [2, 3].contains(error.osError?.errorCode)
            ? SaveStatus.deleted
            : SaveStatus.failed,
      );
    } catch (error) {
      _errors[id] = error;
      _status(id, SaveStatus.failed);
    }
    return false;
  }

  /// Serialize probes with our writes; never let an older read win a race.
  Future<bool> refreshExternal() {
    final result = _queue
        .catchError((Object _) {})
        .then((_) => _refreshExternal());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<bool> _refreshExternal() async {
    var changed = false;
    for (final candidate in ref.read(workspaceProvider).documents.toList()) {
      if (candidate.path == null) continue;
      try {
        final disk = await File(candidate.path!).readAsString();
        if (!ref.mounted) return changed;
        final doc = ref
            .read(workspaceProvider)
            .documents
            .where((d) => d.id == candidate.id && d.path == candidate.path)
            .firstOrNull;
        if (doc == null) continue;
        if (disk == doc.text) {
          if (doc.dirty) {
            ref
                .read(workspaceProvider.notifier)
                .acknowledgeSaved(doc.id, doc.path!, disk);
            changed = true;
          }
          _conflicts.remove(doc.id);
          if (state[doc.id] != SaveStatus.saved) {
            _status(doc.id, SaveStatus.saved);
          }
        } else if (doc.dirty) {
          if (disk != doc.saved) {
            _conflict(doc.id, doc.path!, disk);
          } else if (state[doc.id] == SaveStatus.conflict) {
            _conflicts.remove(doc.id);
            retry(doc.id);
          }
        } else {
          final refreshed = ref
              .read(workspaceProvider.notifier)
              .refreshSaved(doc.id, doc.path!, doc.saved, disk);
          if (refreshed) {
            _conflicts.remove(doc.id);
            _status(doc.id, SaveStatus.saved);
          }
          changed = refreshed || changed;
        }
      } on FileSystemException {
        // Deletion sync owns removal; a permission error is not deletion.
      } on FormatException catch (error) {
        _errors[candidate.id] = error;
        _status(candidate.id, SaveStatus.failed);
      }
    }
    return changed;
  }

  void retry(String id) {
    _conflicts.remove(id);
    _errors.remove(id);
    _status(id, SaveStatus.pending);
  }
}
