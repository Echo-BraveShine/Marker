import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const mobilePdfChannel = MethodChannel('marker/mobilePdf');

/// Cancellation releases the native job; it cannot invalidate completed output
/// or hide the original rendering error when an activity/scene has gone away.
Future<Uint8List> renderNativeMobilePdf(String html) async {
  try {
    final bytes = await mobilePdfChannel
        .invokeMethod<Uint8List>('render', {'html': html})
        .timeout(const Duration(seconds: 95));
    if (bytes == null || bytes.isEmpty) throw StateError('Empty PDF');
    return bytes;
  } finally {
    try {
      await mobilePdfChannel
          .invokeMethod<void>('cancel')
          .timeout(const Duration(seconds: 3));
    } on Exception catch (error) {
      debugPrint('Native PDF cleanup failed: $error');
    }
  }
}
