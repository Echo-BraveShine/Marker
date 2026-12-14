import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/markdown_typing_formatter.dart';
import 'package:marker/src/widgets/editor_undo_controller.dart';

const platforms = TargetPlatformVariant({
  TargetPlatform.macOS,
  TargetPlatform.windows,
  TargetPlatform.linux,
  TargetPlatform.iOS,
  TargetPlatform.android,
});

void main() {
  late TextEditingController editor;
  late EditorUndoController history;
  late FocusNode focus;
  Future<void> launch(WidgetTester tester, String source) async {
    editor = TextEditingController.fromValue(
      TextEditingValue(
        text: source,
        selection: TextSelection.collapsed(offset: source.length),
      ),
    );
    history = EditorUndoController();
    focus = FocusNode();
    history.bind(focus);
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoTextField(
          maxLines: null,
          controller: editor,
          undoController: history,
          focusNode: focus,
          inputFormatters: const [MarkdownTypingFormatter()],
        ),
      ),
    );
    await tester.tap(find.byType(CupertinoTextField));
    await tester.pump(const Duration(milliseconds: 600));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      history.dispose();
      focus.dispose();
      editor.dispose();
    });
  }

  for (final source in ['(', '"', '  \n', '- \n']) {
    testWidgets(
      'undo restores literal ${source.replaceAll('\n', 'newline')} exactly',
      (tester) async {
        await launch(tester, source);
        final initial = TextEditingValue(
          text: source,
          selection: TextSelection.collapsed(offset: source.length),
        );
        await tester.enterText(
          find.byType(CupertinoTextField),
          source.substring(0, source.length - 1),
        );
        await tester.pump(const Duration(milliseconds: 600));
        history.undo();
        expect(tester.takeException(), isNull);
        expect(editor.value, initial);
        expect(EditorUndoController.replaying, isFalse);
      },
      variant: platforms,
    );
  }
  testWidgets(
    'redo restores history but ordinary typing still completes brackets',
    (tester) async {
      await launch(tester, '');
      const literal = TextEditingValue(
        text: '(',
        selection: TextSelection.collapsed(offset: 1),
      );
      editor.value = literal;
      await tester.pump(const Duration(milliseconds: 600));
      history.undo();
      expect(editor.text, '');
      history.redo();
      expect(tester.takeException(), isNull);
      expect(editor.value, literal);
      await tester.enterText(find.byType(CupertinoTextField), '((');
      expect(editor.text, '(()');
    },
    variant: platforms,
  );

  testWidgets('hardware shortcuts use guarded history replay', (tester) async {
    await launch(tester, '(');
    await tester.enterText(find.byType(CupertinoTextField), '');
    await tester.pump(const Duration(milliseconds: 600));
    final platform = defaultTargetPlatform;
    final apple =
        platform == TargetPlatform.macOS || platform == TargetPlatform.iOS;
    final modifier = apple
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(modifier);
    expect(tester.takeException(), isNull);
    expect(editor.text, '(');
  }, variant: platforms);

  testWidgets(
    'iOS native undo gestures use guarded history replay',
    (tester) async {
      await launch(tester, '(');
      await tester.enterText(find.byType(CupertinoTextField), '');
      await tester.pump(const Duration(milliseconds: 600));
      expect(UndoManager.client, same(history));
      UndoManager.client!.handlePlatformUndo(UndoDirection.undo);
      expect(tester.takeException(), isNull);
      expect(editor.text, '(');
      UndoManager.client!.handlePlatformUndo(UndoDirection.redo);
      expect(editor.text, '');
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
}
