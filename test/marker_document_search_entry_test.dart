import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/theme/marker_app_theme.dart';
import 'package:marker/src/widgets/marker_document_search_entry.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'search entry fits desktop and narrow mobile in ${dark ? 'dark' : 'light'}',
      (tester) async {
        var taps = 0;
        final boundary = GlobalKey();
        Widget entry(
          double width, {
          bool mobile = false,
          bool enabled = true,
        }) => MaterialApp(
          theme: dark ? MarkerAppTheme().dark() : MarkerAppTheme().light(),
          home: Center(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox(
                width: width,
                child: MarkerDocumentSearchEntry(
                  label: 'Dokument suchen · 查找文档',
                  shortcut: '⌘P',
                  mobile: mobile,
                  onPressed: enabled ? () => taps++ : null,
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(entry(204));
        await tester.pumpAndSettle();
        expect(find.text('⌘P'), findsOneWidget);
        expect(
          tester.getSize(find.byType(MarkerDocumentSearchEntry)).height,
          28,
        );
        final point = tester.getTopLeft(find.byType(MarkerDocumentSearchEntry));
        await tester.tapAt(point + const Offset(2, 16));
        expect(taps, 1);
        final output = Platform.environment['MARKER_SEARCH_ENTRY_PREVIEW'];
        if (output != null) {
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 3);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            await Directory(output).create(recursive: true);
            await File(
              '$output/${dark ? 'dark' : 'light'}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
          });
        }
        await tester.pumpWidget(entry(144, mobile: true));
        await tester.pumpAndSettle();
        expect(find.text('⌘P'), findsNothing);
        expect(
          tester.getSize(find.byType(MarkerDocumentSearchEntry)).height,
          44,
        );
        expect(
          tester
              .getSize(find.byKey(const Key('document-search-surface')))
              .height,
          28,
        );
        final mobileTop = tester.getTopLeft(
          find.byType(MarkerDocumentSearchEntry),
        );
        await tester.tapAt(mobileTop + const Offset(20, 2));
        expect(
          taps,
          2,
          reason: 'The space above the compact surface remains tappable',
        );
        await tester.pumpWidget(entry(144, mobile: true, enabled: false));
        await tester.tap(find.byType(MarkerDocumentSearchEntry));
        expect(taps, 2);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
