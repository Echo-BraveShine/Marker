import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/export/document_exporter.dart';
import 'package:marker/src/l10n/message_catalog.dart';

void main() {
  test(
    'export errors honor the explicit language for every failure category',
    () {
      for (final language in ['de', 'fr', 'ja', 'ko', 'zh-Hant', 'en']) {
        expect(
          exportFailureMessage(
            const FileSystemException('denied', 'file'),
            chinese: true,
            languageTag: language,
          ),
          messageForLanguage(language, AppMessage.exportFileAccessFailed, {
            'p0': 'file',
          }),
        );
        expect(
          exportFailureMessage(
            const HttpException('offline'),
            chinese: true,
            languageTag: language,
          ),
          messageForLanguage(language, AppMessage.exportNetworkImageFailed),
        );
        expect(
          exportFailureMessage(
            PlatformException(code: 'render', message: 'details'),
            chinese: true,
            languageTag: language,
          ),
          messageForLanguage(language, AppMessage.exportIncomplete, {
            'p0': 'details',
          }),
        );
      }
    },
  );
}
