import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/widgets/mobile_pdf_renderer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(mobilePdfChannel, null));

  for (final unavailable in [false, true]) {
    test('PDF survives cleanup failure (missing host: $unavailable)', () async {
      final calls = <String>[];
      final bytes = Uint8List.fromList([37, 80, 68, 70]);
      messenger.setMockMethodCallHandler(mobilePdfChannel, (call) async {
        calls.add(call.method);
        if (call.method == 'render') return bytes;
        if (unavailable) throw MissingPluginException();
        throw PlatformException(code: 'activity-destroyed');
      });
      expect(await renderNativeMobilePdf('<html/>'), bytes);
      expect(calls, ['render', 'cancel']);
    });
  }

  test(
    'unresponsive cleanup cannot leave a completed PDF waiting forever',
    () async {
      messenger.setMockMethodCallHandler(mobilePdfChannel, (call) async {
        if (call.method == 'render') {
          return Uint8List.fromList([37, 80, 68, 70]);
        }
        return Completer<Object?>().future;
      });
      expect(
        await renderNativeMobilePdf(
          '<html/>',
        ).timeout(const Duration(seconds: 5)),
        isNotEmpty,
      );
    },
  );

  test('cleanup error does not replace the original render failure', () async {
    messenger.setMockMethodCallHandler(mobilePdfChannel, (call) async {
      throw PlatformException(
        code: call.method == 'render' ? 'render-failed' : 'cleanup-failed',
      );
    });
    await expectLater(
      renderNativeMobilePdf('<html/>'),
      throwsA(
        isA<PlatformException>().having((e) => e.code, 'code', 'render-failed'),
      ),
    );
  });

  test('empty output is rejected and the next export can succeed', () async {
    var attempts = 0, cleanups = 0;
    messenger.setMockMethodCallHandler(mobilePdfChannel, (call) async {
      if (call.method == 'cancel') {
        cleanups++;
        return null;
      }
      return ++attempts == 1
          ? Uint8List(0)
          : Uint8List.fromList([37, 80, 68, 70]);
    });
    await expectLater(renderNativeMobilePdf('<html/>'), throwsStateError);
    expect(await renderNativeMobilePdf('<html/>'), isNotEmpty);
    expect(cleanups, 2);
  });
}
