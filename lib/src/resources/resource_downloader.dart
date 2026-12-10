import 'dart:io';
import 'dart:typed_data';
import '../l10n/message_catalog.dart';
import 'resource_models.dart';
import 'resource_image_reader.dart';

/// Bounded image downloads with redirect validation and cooperative cancellation.
class ResourceDownloader {
  Future<ResourceInput> download(
    String source,
    ResourceCancellation cancellation,
  ) async {
    var uri = Uri.parse(source);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..findProxy = HttpClient.findProxyFromEnvironment;
    void abort() => client.close(force: true);
    cancellation.listen(abort);
    try {
      for (var hop = 0; hop < 6; hop++) {
        cancellation.check();
        if (!['http', 'https'].contains(uri.scheme) ||
            uri.userInfo.isNotEmpty) {
          throw const ResourceFailure.localized(AppMessage.unsupportedImageURL);
        }
        final request = await client
            .getUrl(uri)
            .timeout(const Duration(seconds: 12));
        request.followRedirects = false;
        final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
        if (response.isRedirect &&
            response.headers.value(HttpHeaders.locationHeader) != null) {
          uri = uri.resolve(
            response.headers.value(HttpHeaders.locationHeader)!,
          );
          await response.take(0).drain<void>();
          continue;
        }
        if (response.statusCode != 200) {
          throw ResourceFailure.localized(AppMessage.downloadFailedHTTPValue, {
            "p0": response.statusCode,
          });
        }
        if (response.contentLength > resourceMaxImageBytes) {
          throw const ResourceFailure.localized(AppMessage.imageExceeds50MB2);
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.timeout(
          const Duration(seconds: 15),
        )) {
          cancellation.check();
          if (bytes.length + chunk.length > resourceMaxImageBytes) {
            throw const ResourceFailure.localized(AppMessage.imageExceeds50MB2);
          }
          bytes.add(chunk);
        }
        final data = bytes.takeBytes();
        ResourceImageReader.format(data);
        return ResourceInput(
          name: uri.pathSegments.lastOrNull ?? 'image',
          bytes: data,
        );
      }
      throw const ResourceFailure.localized(AppMessage.tooManyImageRedirects);
    } catch (_) {
      cancellation.check();
      rethrow;
    } finally {
      cancellation.unlisten(abort);
      client.close(force: true);
    }
  }
}
