import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/marker_document_panes.dart';

void main() {
  for (final width in [420.0, 1200.0]) {
    testWidgets('pane elements survive all modes at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Widget page(int mode) => CupertinoApp(
        home: MarkerDocumentPanes(
          mode: mode,
          ratio: .5,
          editor: const CupertinoTextField(key: Key('input')),
          preview: const CupertinoTextField(key: Key('output')),
          divider: const SizedBox(),
        ),
      );
      await tester.pumpWidget(page(1));
      final input = tester.state(find.byKey(const Key('input')));
      final output = tester.state(find.byKey(const Key('output')));
      for (final mode in [2, 1, 0, 1]) {
        await tester.pumpWidget(page(mode));
        expect(
          tester.state(find.byKey(const Key('input'), skipOffstage: false)),
          same(input),
        );
        expect(
          tester.state(find.byKey(const Key('output'), skipOffstage: false)),
          same(output),
        );
        expect(
          find.byKey(const Key('input')),
          mode == 2 ? findsNothing : findsOneWidget,
        );
        expect(
          find.byKey(const Key('output')),
          mode == 0 ? findsNothing : findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
