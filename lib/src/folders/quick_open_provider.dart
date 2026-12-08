import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:path/path.dart' as p;
part 'quick_open_provider.freezed.dart';

@freezed
abstract class QuickOpenQuery with _$QuickOpenQuery {
  const factory QuickOpenQuery({
    @Default('') String text,
    @Default(0) int selected,
  }) = _QuickOpenQuery;
}

final quickOpenQueryProvider =
    NotifierProvider.autoDispose<QuickOpenController, QuickOpenQuery>(
      QuickOpenController.new,
    );

class QuickOpenController extends Notifier<QuickOpenQuery> {
  @override
  QuickOpenQuery build() => const QuickOpenQuery();
  void query(String value) => state = QuickOpenQuery(text: value);
  void select(int value) => state = state.copyWith(selected: value);
}

typedef QuickOpenIndex = ({List<String> paths, bool limited});
final quickOpenIndexProvider = FutureProvider.autoDispose
    .family<QuickOpenIndex, String?>((ref, root) async {
      if (root == null) return (paths: const <String>[], limited: false);
      var alive = true;
      ref.onDispose(() => alive = false);
      return indexWorkspaceDocuments(root, alive: () => alive);
    }, retry: (_, _) => null);

Future<QuickOpenIndex> indexWorkspaceDocuments(
  String root, {
  bool Function()? alive,
}) async {
  final pending = [(path: root, depth: 0)];
  final paths = <String>[];
  var entries = 0, limited = false;
  while (pending.isNotEmpty && (alive?.call() ?? true)) {
    final directory = pending.removeLast();
    await for (final entry in Directory(
      directory.path,
    ).list(followLinks: false)) {
      if (alive?.call() == false) return (paths: paths, limited: true);
      if (++entries > 20000 || paths.length >= 5000) {
        return (paths: paths, limited: true);
      }
      final name = p.basename(entry.path);
      if (name.startsWith('.') || name == 'assets' || name == 'node_modules') {
        continue;
      }
      if (entry is Directory) {
        if (directory.depth < 24) {
          pending.add((path: entry.path, depth: directory.depth + 1));
        } else {
          limited = true;
        }
      } else if (entry is File &&
          ['.md', '.markdown'].contains(p.extension(name).toLowerCase())) {
        paths.add(entry.path);
      }
    }
  }
  paths.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return (paths: paths, limited: limited);
}

typedef QuickOpenEntry = ({String name, String? path, String? id});
List<QuickOpenEntry> filterQuickDocuments(
  List<QuickOpenEntry> entries,
  String query,
) {
  final tokens = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty)
      .toList();
  final ranked = <({QuickOpenEntry entry, int score, int index})>[];
  final seen = <String>{};
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final key = entry.path == null
        ? 'id:${entry.id}'
        : p.normalize(entry.path!);
    if (!seen.add(Platform.isWindows ? key.toLowerCase() : key)) continue;
    final name = entry.name.toLowerCase(),
        path = (entry.path ?? '').toLowerCase();
    if (tokens.every((t) => name.contains(t) || path.contains(t))) {
      ranked.add((
        entry: entry,
        score: tokens.isEmpty || name.startsWith(tokens.join(' '))
            ? 0
            : tokens.every(name.contains)
            ? 1
            : 2,
        index: i,
      ));
    }
  }
  ranked.sort((a, b) {
    final score = a.score.compareTo(b.score);
    return score == 0 ? a.index.compareTo(b.index) : score;
  });
  return ranked.take(100).map((r) => r.entry).toList();
}
