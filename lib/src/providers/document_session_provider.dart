import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
part 'document_session_provider.freezed.dart';

@freezed
abstract class DocumentSession with _$DocumentSession {
  const factory DocumentSession({
    @Default(0) int base,
    @Default(0) int extent,
    @Default(0) int editorAnchor,
    @Default(0) double editorInset,
    @Default(0) int previewLine,
    @Default(0) double previewInset,
    @Default(1) int mode,
    @Default(.5) double ratio,
  }) = _DocumentSession;
}

final documentSessionsProvider =
    NotifierProvider<DocumentSessions, Map<String, DocumentSession>>(
      DocumentSessions.new,
    );

/// Small independent metadata: scrolling never serializes document contents.
class DocumentSessions extends Notifier<Map<String, DocumentSession>> {
  late Future<void> ready;
  Future<void> _writes = Future.value();
  String? _lastSavedJson;
  final _touched = <String>{};
  @override
  Map<String, DocumentSession> build() {
    ready = Future.microtask(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final data =
            jsonDecode(prefs.getString('documentSessionsV1') ?? '{}') as Map;
        if (!ref.mounted) return;
        final restored = <String, DocumentSession>{};
        for (final entry in data.entries) {
          if (entry.key is! String ||
              entry.value is! Map ||
              _touched.contains(entry.key)) {
            continue;
          }
          final v = entry.value as Map;
          int integer(String key, int fallback) =>
              (v[key] as num?)?.toInt().clamp(0, 0x7fffffff) ?? fallback;
          double decimal(String key, double fallback) {
            final value = (v[key] as num?)?.toDouble();
            return value != null && value.isFinite ? value : fallback;
          }

          restored[entry.key as String] = DocumentSession(
            base: integer('base', 0),
            extent: integer('extent', 0),
            editorAnchor: integer('editorAnchor', 0),
            editorInset: decimal('editorInset', 0),
            previewLine: integer('previewLine', 0),
            previewInset: decimal('previewInset', 0).clamp(0, 1000000),
            mode: integer('mode', 1).clamp(0, 2),
            ratio: decimal('ratio', .5).clamp(.2, .8),
          );
        }
        state = {...restored, ...state};
      } catch (_) {
        /* Damaged view metadata must not prevent opening documents. */
      }
    });
    return {};
  }

  static String pathKey(String path, {String? mobileRoot}) {
    final key = mobileRoot != null && p.isWithin(mobileRoot, path)
        ? 'mobile:${p.relative(path, from: mobileRoot)}'
        : p.normalize(p.absolute(path));
    return 'path:${Platform.isWindows ? key.toLowerCase() : key}';
  }

  void rememberPath(String key, DocumentSession session) {
    final next = Map<String, DocumentSession>.of(state)..remove(key);
    next[key] = session;
    final saved = next.keys.where((key) => key.startsWith('path:')).toList();
    for (final key in saved.take((saved.length - 128).clamp(0, saved.length))) {
      next.remove(key);
    }
    _touched.add(key);
    state = next;
  }

  void remember(String id, DocumentSession session) {
    _touched.add(id);
    if (state[id] != session) state = {...state, id: session};
  }

  Future<void> save() {
    final snapshot = state;
    return _writes = _writes.catchError((Object _) {}).then((_) async {
      final raw = jsonEncode({
        for (final entry in snapshot.entries)
          entry.key: {
            'base': entry.value.base,
            'extent': entry.value.extent,
            'editorAnchor': entry.value.editorAnchor,
            'editorInset': entry.value.editorInset,
            'previewLine': entry.value.previewLine,
            'previewInset': entry.value.previewInset,
            'mode': entry.value.mode,
            'ratio': entry.value.ratio,
          },
      });
      if (raw == _lastSavedJson) return;
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString('documentSessionsV1', raw)) {
        throw StateError('Could not save document positions');
      }
      _lastSavedJson = raw;
    });
  }

  void retain(Set<String> ids) {
    _touched.addAll(
      state.keys.where((id) => !id.startsWith('path:') && !ids.contains(id)),
    );
    state = {
      for (final entry in state.entries)
        if (ids.contains(entry.key) || entry.key.startsWith('path:'))
          entry.key: entry.value,
    };
  }
}
