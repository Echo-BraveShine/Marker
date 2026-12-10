import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:marker/src/export/document_export_workflow.dart';
import 'package:marker/src/export/document_exporter.dart';
import 'package:marker/src/export/export_destination.dart';
import 'package:marker/src/resources/resource_service.dart';

void main() {
  late Directory root;
  late DocumentExportWorkflow workflow;
  var renders = 0;
  final accesses = <String>[];
  Future<T> access<T>(String directory, Future<T> Function() operation) async {
    accesses.add(directory);
    return operation();
  }

  DocumentExportSnapshot snapshot({String? path}) => DocumentExportSnapshot(
    source: '# Captured',
    title: '中文.MD',
    documentPath: path,
    dark: true,
  );
  setUp(() async {
    root = await Directory.systemTemp.createTemp('marker-export-workflow-');
    renders = 0;
    accesses.clear();
    workflow = DocumentExportWorkflow(
      renderDocument:
          ({
            required source,
            required title,
            documentPath,
            required options,
            required dark,
          }) async {
            renders++;
            expect(source, '# Captured');
            expect(dark, isTrue);
            return Uint8List.fromList([1, 2, 3]);
          },
    );
  });
  tearDown(() => root.delete(recursive: true));

  test('mobile split PNG metadata matches a ZIP; desktop remains PNG', () {
    const options = DocumentExportOptions(
      format: DocumentExportFormat.png,
      splitPng: true,
    );
    final mobile = snapshot().artifact(options, mobile: true);
    expect(
      (mobile.filename, mobile.extension, mobile.mime),
      ('中文-images.zip', 'zip', 'application/zip'),
    );
    expect(snapshot().artifact(options).filename, '中文.png');
    for (final format in DocumentExportFormat.values) {
      expect(
        snapshot()
            .artifact(DocumentExportOptions(format: format), mobile: true)
            .extension,
        format.name,
      );
    }
  });

  test('unsafe destination is rejected before rendering', () async {
    final source = File(p.join(root.path, 'source.md'));
    await source.writeAsString('keep');
    await expectLater(
      workflow.saveToFile(
        snapshot: snapshot(path: source.path),
        options: const DocumentExportOptions(),
        selectedPath: source.path,
        withAccess: access,
        canContinue: () => true,
      ),
      throwsA(isA<ExportDestinationException>()),
    );
    expect(renders, 0);
    expect(accesses, isEmpty);
    expect(await source.readAsString(), 'keep');
  });

  test(
    'source access and target access wrap rendering and publication',
    () async {
      final source = File(p.join(root.path, 'source.md'));
      await source.writeAsString('keep');
      final destination = await Directory(p.join(root.path, 'output')).create();
      final target = p.join(destination.path, 'export.pdf');
      final saved = await workflow.saveToFile(
        snapshot: snapshot(path: source.path),
        options: const DocumentExportOptions(),
        selectedPath: target,
        withAccess: access,
        canContinue: () => true,
      );
      expect(saved, target);
      expect(accesses, [root.path, destination.path]);
      expect(await File(target).readAsBytes(), [1, 2, 3]);
      expect(await source.readAsString(), 'keep');
    },
  );

  test('closing the page during rendering does not publish a file', () async {
    final target = p.join(root.path, 'export.pdf');
    expect(
      await workflow.saveToFile(
        snapshot: snapshot(),
        options: const DocumentExportOptions(),
        selectedPath: target,
        withAccess: access,
        canContinue: () => renders == 0,
      ),
      isNull,
    );
    expect(renders, 1);
    expect(await File(target).exists(), isFalse);
  });

  test(
    'cancelled source authorization leaves the existing destination untouched',
    () async {
      final target = File(p.join(root.path, 'export.pdf'));
      await target.writeAsString('keep');
      Future<T> denied<T>(
        String directory,
        Future<T> Function() operation,
      ) async => throw ResourceCancelled();
      await expectLater(
        workflow.saveToFile(
          snapshot: snapshot(path: p.join(root.path, 'note.md')),
          options: const DocumentExportOptions(),
          selectedPath: target.path,
          withAccess: denied,
          canContinue: () => true,
        ),
        throwsA(isA<ResourceCancelled>()),
      );
      expect(renders, 0);
      expect(await target.readAsString(), 'keep');
    },
  );

  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.iOS,
    TargetPlatform.android,
  ]) {
    for (final format in DocumentExportFormat.values) {
      test(
        '$platform $format shares the captured payload after source authorization',
        () async {
          final mobile =
              platform == TargetPlatform.iOS ||
              platform == TargetPlatform.android;
          var publications = 0;
          final options = DocumentExportOptions(format: format, splitPng: true);
          expect(
            await workflow.deliver(
              snapshot: snapshot(path: p.join(root.path, 'note.md')),
              options: options,
              mobile: mobile,
              withAccess: access,
              canContinue: () => true,
              publish: (bytes, artifact) async {
                publications++;
                expect(bytes, [1, 2, 3]);
                expect(
                  artifact.extension,
                  mobile && format == DocumentExportFormat.png
                      ? 'zip'
                      : format.name,
                );
              },
            ),
            isTrue,
          );
          expect(publications, 1);
          expect(renders, 1);
          expect(accesses, [root.path]);
        },
      );
    }
  }
  test(
    'leaving during source authorization skips rendering and sharing',
    () async {
      var alive = true, publications = 0;
      Future<T> delayed<T>(
        String directory,
        Future<T> Function() operation,
      ) async {
        alive = false;
        return operation();
      }

      expect(
        await workflow.deliver(
          snapshot: snapshot(path: p.join(root.path, 'note.md')),
          options: const DocumentExportOptions(),
          mobile: true,
          withAccess: delayed,
          canContinue: () => alive,
          publish: (_, _) async {
            publications++;
          },
        ),
        isFalse,
      );
      expect((renders, publications), (0, 0));
    },
  );
  test('leaving while rendering skips the native share sheet', () async {
    var publications = 0;
    expect(
      await workflow.deliver(
        snapshot: snapshot(),
        options: const DocumentExportOptions(),
        mobile: true,
        withAccess: access,
        canContinue: () => renders == 0,
        publish: (_, _) async {
          publications++;
        },
      ),
      isFalse,
    );
    expect((renders, publications), (1, 0));
  });
  test(
    'revoked destination access never overwrites an existing export',
    () async {
      final target = File(p.join(root.path, 'keep.pdf'));
      await target.writeAsString('keep');
      Future<T> revoked<T>(
        String directory,
        Future<T> Function() operation,
      ) async => throw const FileSystemException('permission denied');
      await expectLater(
        workflow.saveToFile(
          snapshot: snapshot(),
          options: const DocumentExportOptions(),
          selectedPath: target.path,
          withAccess: revoked,
          canContinue: () => true,
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await target.readAsString(), 'keep');
    },
  );
  test('empty or failed render cannot publish to any destination', () async {
    for (final failure in [false, true]) {
      final broken = DocumentExportWorkflow(
        renderDocument:
            ({
              required source,
              required title,
              documentPath,
              required options,
              required dark,
            }) async {
              if (failure) throw TimeoutException('render');
              return Uint8List(0);
            },
      );
      var published = false;
      await expectLater(
        broken.deliver(
          snapshot: snapshot(),
          options: const DocumentExportOptions(),
          mobile: true,
          withAccess: access,
          canContinue: () => true,
          publish: (_, _) async {
            published = true;
          },
        ),
        throwsA(
          failure ? isA<TimeoutException>() : isA<ExportDestinationException>(),
        ),
      );
      expect(published, isFalse);
    }
  });
}
