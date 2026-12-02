import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/linux_window_frame.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('window_manager'),
          (_) async => false,
        );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('window_manager'), null);
  });
  Future<void> show(
    WidgetTester tester, {
    bool enabled = true,
    GlobalKey? boundary,
  }) async {
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox(
            width: 100,
            height: 80,
            child: LinuxWindowFrame(
              enabled: enabled,
              child: const ColoredBox(color: Color(0xff34b7a7)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  BorderRadiusGeometry radius(WidgetTester tester) => tester
      .widget<ClipRRect>(find.byKey(const Key('linux-window-corners')))
      .borderRadius;

  testWidgets(
    'both bottom corners render transparent without clipping the top',
    (tester) async {
      final boundary = GlobalKey();
      await show(tester, boundary: boundary);
      final render =
          boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int alpha(int x, int y) => bytes.getUint8((y * 100 + x) * 4 + 3);
        expect(alpha(0, 79), 0);
        expect(alpha(99, 79), 0);
        expect(alpha(50, 79), 255);
        expect(alpha(0, 0), 255);
        image.dispose();
      });
    },
  );
  testWidgets('maximize and full screen remove rounding until restored', (
    tester,
  ) async {
    await show(tester);
    final listener =
        tester.state(find.byType(LinuxWindowFrame)) as WindowListener;
    expect(
      radius(tester),
      const BorderRadius.vertical(bottom: Radius.circular(10)),
    );
    listener.onWindowMaximize();
    await tester.pump();
    expect(radius(tester), BorderRadius.zero);
    listener.onWindowEnterFullScreen();
    listener.onWindowUnmaximize();
    await tester.pump();
    expect(radius(tester), BorderRadius.zero);
    listener.onWindowLeaveFullScreen();
    await tester.pump();
    expect(
      radius(tester),
      const BorderRadius.vertical(bottom: Radius.circular(10)),
    );
  });
  testWidgets('other platforms retain their own window shape', (tester) async {
    await show(tester, enabled: false);
    expect(find.byKey(const Key('linux-window-corners')), findsNothing);
  });
}
