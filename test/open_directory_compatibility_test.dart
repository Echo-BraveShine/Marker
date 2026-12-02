import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marker/src/resources/resource_provider.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  setUp(
    () async =>
        root = await Directory.systemTemp.createTemp('marker-open-directory-'),
  );
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ResourcePlatform.channel, null);
    await root.delete(recursive: true);
  });
  test(
    'old native host opens exact Unicode directory via existing launcher',
    () async {
      final directory = await Directory(
        p.join(root.path, 'Marker Examples 中文 # %'),
      ).create();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            ResourcePlatform.channel,
            (_) async => throw MissingPluginException(),
          );
      Uri? launched;
      await ResourcePlatform(
        directoryLauncher: (uri) async {
          launched = uri;
          return true;
        },
      ).openDirectory(directory.path);
      expect(launched, directory.absolute.uri);
      expect(launched!.toFilePath(), directory.absolute.uri.toFilePath());
    },
  );
  test('current native host does not launch a second window', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ResourcePlatform.channel, (_) async => null);
    await ResourcePlatform(
      directoryLauncher: (_) async => fail('Duplicate open'),
    ).openDirectory(root.path);
  });
  test('missing directory does not launch a different location', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          ResourcePlatform.channel,
          (_) async => throw MissingPluginException(),
        );
    await expectLater(
      ResourcePlatform(
        directoryLauncher: (_) async => fail('Wrong folder'),
      ).openDirectory(p.join(root.path, 'missing')),
      throwsA(isA<FileSystemException>()),
    );
  });
  test('launcher failures remain visible', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          ResourcePlatform.channel,
          (_) async => throw MissingPluginException(),
        );
    await expectLater(
      ResourcePlatform(
        directoryLauncher: (_) async => false,
      ).openDirectory(root.path),
      throwsA(isA<PlatformException>()),
    );
  });
}
