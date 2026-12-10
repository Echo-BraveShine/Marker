import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../l10n/message_catalog.dart';
import 'resource_models.dart';

class ResourceImageReader {
  const ResourceImageReader({this.validateImage});
  final Future<void> Function(Uint8List)? validateImage;
  static String format(Uint8List data) {
    bool starts(List<int> magic) =>
        data.length >= magic.length &&
        List.generate(magic.length, (i) => data[i] == magic[i]).every((v) => v);
    if (starts([137, 80, 78, 71, 13, 10, 26, 10])) return '.png';
    if (starts([255, 216, 255])) return '.jpg';
    if (starts([71, 73, 70, 56])) return '.gif';
    if (starts([66, 77])) return '.bmp';
    if (starts([82, 73, 70, 70]) &&
        data.length > 12 &&
        ascii.decode(data.sublist(8, 12)) == 'WEBP') {
      return '.webp';
    }
    throw const ResourceFailure.localized(
      AppMessage.invalidImageUsePNGJPEGGIFWebPOrBMP,
    );
  }

  Future<Uint8List> read(ResourceInput input) async {
    Uint8List bytes;
    if (input.bytes != null) {
      bytes = input.bytes!;
    } else {
      final file = File(input.path!);
      if (await file.length() > resourceMaxImageBytes) {
        throw const ResourceFailure.localized(AppMessage.imageExceeds50MB);
      }
      bytes = await file.readAsBytes();
    }
    if (bytes.length > resourceMaxImageBytes) {
      throw const ResourceFailure.localized(AppMessage.imageExceeds50MB2);
    }
    format(bytes);
    await validateImage?.call(bytes);
    return bytes;
  }
}
