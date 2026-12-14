import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show MaterialApp, SelectableText, SelectionArea;
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_text_context_menu.dart';

void main() {
  for (final preview in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        '${preview ? 'preview' : 'editor'} uses shared menu in $dark',
        (tester) async {
          final controller = TextEditingController(text: 'Hello Marker');
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? MarkerAppTheme().dark() : MarkerAppTheme().light(),
              home: Center(
                child: SizedBox(
                  width: 400,
                  child: preview
                      ? const SelectableText(
                          'Hello Marker',
                          contextMenuBuilder: markerTextContextMenu,
                        )
                      : CupertinoTextField(
                          controller: controller,
                          contextMenuBuilder: markerTextContextMenu,
                        ),
                ),
              ),
            ),
          );
          await tester.tap(find.byType(EditableText));
          await tester.pump();
          final state = tester.state<EditableTextState>(
            find.byType(EditableText),
          );
          state.widget.controller.selection = const TextSelection(
            baseOffset: 0,
            extentOffset: 5,
          );
          state.showToolbar();
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('marker-text-context-menu')),
            findsOneWidget,
          );
          expect(find.text('Copy'), findsOneWidget);
          if (preview) expect(find.text('Cut'), findsNothing);
          await tester.tap(find.text('Copy'));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('marker-text-context-menu')),
            findsNothing,
          );
          await tester.pumpWidget(const SizedBox.shrink());
          controller.dispose();
        },
      );
    }
  }
  testWidgets('preview selection region uses the shared copy menu', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MarkerAppTheme().light(),
        home: const Center(
          child: SelectionArea(
            contextMenuBuilder: markerPreviewContextMenu,
            child: Text('Hello Marker'),
          ),
        ),
      ),
    );
    await tester.longPress(find.text('Hello Marker'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('marker-text-context-menu')), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('marker-text-context-menu')), findsNothing);
  });
}
