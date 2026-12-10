import '../documents/workspace_disk_service.dart';
import '../mobile/mobile_path_restore.dart';
import '../documents/workspace_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'workspace_state.dart';
export 'workspace_state.dart';

final workspaceProvider = NotifierProvider<WorkspaceNotifier, WorkspaceState>(
  WorkspaceNotifier.new,
);

class WorkspaceNotifier extends Notifier<WorkspaceState> {
  @override
  WorkspaceState build() => const WorkspaceState();
  OpenDocument? get active =>
      state.documents.where((d) => d.id == state.activeId).firstOrNull;
  Future<bool> restore() async {
    final root = await ref.read(mobileDocumentsRootProvider);
    if (!ref.mounted) return false;
    final restored = await ref.read(workspaceStoreProvider).restore(root);
    if (restored == null) return false;
    if (!ref.mounted) return true;
    state = restored.copyWith(documents: _ordered(restored.documents));
    await syncDeletedFiles();
    return true;
  }

  static Future<bool> isDeleted(String path) =>
      WorkspaceDiskService().isDeleted(path);

  Future<bool> syncDeletedFiles({bool Function()? canApply}) async {
    var changed = false;
    for (final candidate in state.documents.toList()) {
      if (candidate.path == null ||
          !await ref
              .read(workspaceDiskServiceProvider)
              .isDeleted(candidate.path!)) {
        continue;
      }
      if (!ref.mounted || canApply?.call() == false) return changed;
      final current = state.documents
          .where((d) => d.id == candidate.id)
          .firstOrNull;
      if (current == null || current.path != candidate.path) continue;
      if (!current.dirty) {
        remove(current.id);
      } else {
        // A detached draft must keep resolving surviving images at their old location.
        final detached = await ref
            .read(workspaceDiskServiceProvider)
            .detachImages(current.text, current.path!);
        if (!ref.mounted || canApply?.call() == false) return changed;
        final latest = state.documents
            .where((d) => d.id == current.id)
            .firstOrNull;
        if (latest != current) continue;
        state = state.copyWith(
          documents: [
            for (final d in state.documents)
              if (d.id == current.id)
                d.copyWith(path: null, text: detached)
              else
                d,
          ],
        );
      }
      changed = true;
    }
    return changed;
  }

  int _timestamp() {
    var latest = DateTime.now().microsecondsSinceEpoch;
    for (final document in state.documents) {
      if (document.lastEdited >= latest) latest = document.lastEdited + 1;
    }
    return latest;
  }

  List<OpenDocument> _ordered(Iterable<OpenDocument> entries) {
    final documents = entries.toList();
    final positions = {
      for (var i = 0; i < documents.length; i++) documents[i].id: i,
    };
    return documents..sort((a, b) {
      final order = b.lastEdited.compareTo(a.lastEdited);
      return order == 0 ? positions[a.id]!.compareTo(positions[b.id]!) : order;
    });
  }

  void add({required String text, required String saved, String? path}) {
    // Clock precision can be coarse on Windows; rapid additions still need
    // distinct IDs so selection, snapshots and restore never alias documents.
    final timestamp = _timestamp();
    final document = OpenDocument(
      id: timestamp.toString(),
      path: path,
      text: text,
      saved: saved,
      lastEdited: timestamp,
    );
    state = state.copyWith(
      documents: [document, ...state.documents],
      activeId: document.id,
    );
  }

  void select(String id) {
    if (state.activeId != id && state.documents.any((d) => d.id == id)) {
      state = state.copyWith(activeId: id);
    }
  }

  void snapshot(String text, String saved, String? path) {
    final current = active;
    if (current == null ||
        current.text == text &&
            current.saved == saved &&
            current.path == path) {
      return;
    }
    state = state.copyWith(
      documents: _ordered([
        for (final d in state.documents)
          if (d.id == state.activeId)
            d.copyWith(
              text: text,
              saved: saved,
              path: path,
              lastEdited: d.text != text ? _timestamp() : d.lastEdited,
            )
          else
            d,
      ]),
    );
  }

  bool refreshSaved(String id, String path, String baseline, String disk) {
    var changed = false;
    final documents = [
      for (final d in state.documents)
        if (d.id == id &&
            d.path == path &&
            !d.dirty &&
            d.saved == baseline &&
            d.text != disk)
          (() {
            changed = true;
            return d.copyWith(text: disk, saved: disk);
          })()
        else
          d,
    ];
    if (changed) state = state.copyWith(documents: documents);
    return changed;
  }

  void acknowledgeSaved(String id, String path, String text) {
    state = state.copyWith(
      documents: [
        for (final d in state.documents)
          if (d.id == id && d.path == path) d.copyWith(saved: text) else d,
      ],
    );
  }

  /// Called while editing/autosave are paused after a filesystem transaction.
  void applyFolderChange(
    Map<String, ({String path, String text})> updates,
    Set<String> removed,
  ) {
    final documents = [
      for (final document in state.documents)
        if (!removed.contains(document.id))
          if (updates[document.id] case final update?)
            document.copyWith(
              path: update.path,
              text: update.text,
              saved: update.text,
            )
          else
            document,
    ];
    state = state.copyWith(
      documents: documents,
      activeId: removed.contains(state.activeId)
          ? documents.firstOrNull?.id
          : state.activeId,
    );
  }

  void remove(String id) {
    final index = state.documents.indexWhere((d) => d.id == id);
    final documents = state.documents.where((d) => d.id != id).toList();
    state = state.copyWith(
      documents: documents,
      activeId: state.activeId == id
          ? (documents.isEmpty
                ? null
                : documents[index.clamp(0, documents.length - 1)].id)
          : state.activeId,
    );
  }

  Future<void> persist() => ref
      .read(workspaceStoreProvider)
      .persist(state, ref.read(mobileDocumentsRootProvider));
}
