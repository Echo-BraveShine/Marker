import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/autosave_provider.dart';
import '../providers/workspace_provider.dart';

final documentLifecycleProvider = Provider(
  (ref) => DocumentLifecycle(
    workspace: ref.read(workspaceProvider.notifier),
    current: () => ref.read(workspaceProvider),
    flush: () => ref.read(autosaveProvider.notifier).flush(),
  ),
);

/// Coordinates the document list; the view owns buffers, sessions and prompts.
class DocumentLifecycle {
  DocumentLifecycle({
    required this.workspace,
    required this.current,
    required this.flush,
    Future<String> Function(String)? readText,
  }) : readText = readText ?? ((path) => File(path).readAsString());
  final WorkspaceNotifier workspace;
  final WorkspaceState Function() current;
  final Future<void> Function() flush;
  final Future<String> Function(String) readText;

  Future<void> select(
    String id, {
    required void Function() snapshot,
    required void Function() loadActive,
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return;
    final state = current();
    if (state.activeId == id || !state.documents.any((d) => d.id == id)) return;
    snapshot();
    workspace.select(id);
    loadActive();
    unawaited(flush());
    await workspace.persist();
  }

  Future<void> open(
    String input, {
    required void Function() snapshot,
    required void Function() loadActive,
    required Future<void> Function() persist,
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return;
    final path = File(input).absolute.path;
    final existing = current().documents
        .where((d) => d.path == path)
        .firstOrNull;
    if (existing != null) {
      await select(
        existing.id,
        snapshot: snapshot,
        loadActive: loadActive,
        canContinue: canContinue,
      );
      return;
    }
    final text = await readText(path);
    if (!canContinue()) return;
    // Another open may have completed while disk IO was pending.
    final duplicate = current().documents
        .where((d) => d.path == path)
        .firstOrNull;
    if (duplicate != null) {
      await select(
        duplicate.id,
        snapshot: snapshot,
        loadActive: loadActive,
        canContinue: canContinue,
      );
      return;
    }
    snapshot();
    workspace.add(text: text, saved: text, path: path);
    loadActive();
    await persist();
  }

  Future<bool> close(
    String id, {
    required bool delete,
    required void Function() snapshot,
    required void Function() loadActive,
    required Future<bool> Function(OpenDocument) confirm,
    required Future<bool> Function(String) confirmDelete,
    required Future<void> Function(String) trash,
    required Future<void> Function() persist,
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return false;
    snapshot();
    final document = current().documents.where((d) => d.id == id).firstOrNull;
    if (document == null) return false;
    bool unchanged() {
      if (!canContinue()) return false;
      final latest = current().documents.where((d) => d.id == id).firstOrNull;
      return latest != null &&
          latest.path == document.path &&
          latest.text == document.text;
    }

    if (delete && document.path != null) {
      if (!await confirmDelete(document.path!) || !unchanged()) return false;
      await trash(document.path!);
    } else if (!await confirm(document)) {
      return false;
    }
    if (!unchanged()) return false;
    final wasActive = current().activeId == id;
    workspace.remove(id);
    if (wasActive) loadActive();
    await persist();
    return true;
  }
}
