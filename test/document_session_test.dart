import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/providers/document_session_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'closed files retain bounded portable positions for reopening',
    () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final sessions = c.read(documentSessionsProvider.notifier);
      await sessions.ready;
      for (var i = 0; i < 150; i++) {
        sessions.rememberPath('path:document-$i', DocumentSession(base: i));
      }
      sessions.retain({});
      expect(c.read(documentSessionsProvider).length, 128);
      expect(c.read(documentSessionsProvider)['path:document-149']?.base, 149);
      expect(
        DocumentSessions.pathKey(
          '/new/sandbox/note.md',
          mobileRoot: '/new/sandbox',
        ),
        DocumentSessions.pathKey(
          '/old/sandbox/note.md',
          mobileRoot: '/old/sandbox',
        ),
      );
    },
  );

  test(
    'per-document positions persist without document content or paths',
    () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer();
      final sessions = c.read(documentSessionsProvider.notifier);
      await sessions.ready;
      sessions.remember(
        'one',
        const DocumentSession(
          base: 20,
          extent: 24,
          editorAnchor: 10,
          previewLine: 8,
          previewInset: 12,
          mode: 2,
          ratio: .7,
        ),
      );
      sessions.remember('two', const DocumentSession(base: 3, mode: 0));
      await sessions.save();
      c.dispose();
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(documentSessionsProvider.notifier).ready;
      expect(restored.read(documentSessionsProvider)['one']?.extent, 24);
      expect(restored.read(documentSessionsProvider)['one']?.mode, 2);
      expect(restored.read(documentSessionsProvider)['two']?.mode, 0);
      final data = jsonDecode(
        (await SharedPreferences.getInstance()).getString(
          'documentSessionsV1',
        )!,
      );
      expect(data['one'].containsKey('text'), isFalse);
      restored.read(documentSessionsProvider.notifier).retain({'two'});
      expect(restored.read(documentSessionsProvider).keys, ['two']);
    },
  );
  test(
    'damaged metadata is ignored and out-of-range geometry is clamped',
    () async {
      SharedPreferences.setMockInitialValues({
        'documentSessionsV1': '{"a":{"mode":99,"ratio":100,"base":-3}}',
      });
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(documentSessionsProvider.notifier).ready;
      final session = c.read(documentSessionsProvider)['a']!;
      expect(session.mode, 2);
      expect(session.ratio, .8);
      expect(session.base, 0);
    },
  );
}
