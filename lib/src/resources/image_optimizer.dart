import 'dart:isolate';
import 'dart:typed_data';
import 'package:image/image.dart' as image;

/// Pure-Dart worker runs off the UI isolate on all five platforms.
Future<({Uint8List bytes, String extension, bool resized})> optimizeImage(
  Uint8List bytes, {
  int maxSide = 1920,
  int quality = 82,
}) => Isolate.run(() {
  if (maxSide < 640 || maxSide > 4096 || quality < 40 || quality > 100) {
    throw ArgumentError('Invalid image optimization settings');
  }
  if (bytes.length > 64 * 1024 * 1024) {
    throw const FormatException('Image is too large');
  }
  // Inspect geometry before allocating the full raster.
  final decoder = image.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null ||
      info.width * info.height > 32000000 ||
      info.numFrames > 1) {
    throw const FormatException('Unsupported or oversized image');
  }
  var decoded = decoder!.decode(bytes);
  if (decoded == null) throw const FormatException('Cannot decode image');
  decoded = image.bakeOrientation(decoded);
  final resized = decoded.width > maxSide || decoded.height > maxSide;
  if (resized) {
    decoded = image.copyResize(
      decoded,
      width: decoded.width >= decoded.height ? maxSide : null,
      height: decoded.height > decoded.width ? maxSide : null,
      interpolation: image.Interpolation.average,
    );
  }
  if (decoded.hasAlpha) {
    return (
      bytes: image.encodePng(decoded, level: 6),
      extension: 'png',
      resized: resized,
    );
  }
  return (
    bytes: image.encodeJpg(decoded, quality: quality),
    extension: 'jpg',
    resized: resized,
  );
});
