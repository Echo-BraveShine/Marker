import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import '../resources/resource_service.dart';
import 'document_workspace.dart';
import 'folder_links.dart';
import 'folder_operations.dart';
part 'workspace_commit.dart';
part 'workspace_in_place.dart';

typedef WorkspaceFile = ({
  String source,
  String name,
  String digest,
  int size,
  bool copy,
});

class WorkspaceIssue {
  const WorkspaceIssue(this.path, this.error, {this.canLocate = true});
  final String path;
  final Object error;
  final bool canLocate;
  bool get denied =>
      error is FileSystemException &&
      [1, 5, 13].contains((error as FileSystemException).osError?.errorCode);
}

/// A read-only preflight followed by an explicit filesystem transaction.
class WorkspacePlan {
  WorkspacePlan._(
    this.source,
    this.directory,
    this.original,
    this.text,
    this.files,
    this.fingerprints,
    this.issues,
    this.referenceCount,
    this.oldManifest,
    this.oldMarker,
  );
  final String source, directory, original, text;
  final List<WorkspaceFile> files;
  final Map<String, String> fingerprints;
  final List<WorkspaceIssue> issues;
  final int referenceCount;
  final String? oldManifest, oldMarker;
  String get target => p.join(directory, p.basename(source));
  String get assets => p.join(directory, 'assets');
  bool get inPlace => p.equals(source, target);
  int get copies => files.where((file) => file.copy).length;
  int get duplicates => referenceCount - files.length;
  String get marker => DocumentWorkspace.marker(target);
  String get manifest {
    final previous = oldManifest == null
        ? <String, dynamic>{}
        : jsonDecode(oldManifest!) as Map<String, dynamic>;
    return jsonEncode({
      ...previous,
      'schema': 1,
      'owner': p.basename(target),
      'createdDirectory': false,
      'files': {
        ...?previous['files'] as Map?,
        for (final file in files)
          file.name: {
            'sha256': file.digest,
            'size': file.size,
            'originalName': p.basename(file.source),
          },
      },
    });
  }

  static Future<WorkspacePlan> prepare(
    String input, {
    Map<String, String> relocated = const {},
    ResourceCancellation? cancellation,
  }) async {
    final source = p.normalize(p.absolute(input));
    if (await FileSystemEntity.type(source, followLinks: false) !=
        FileSystemEntityType.file) {
      throw FileSystemException(
        'Markdown file is unavailable or is a symbolic link',
        source,
      );
    }
    if (await File(source).length() > 16 * 1024 * 1024) {
      throw const ResourceFailure.localized(AppMessage.folderTooLarge);
    }
    final original = await File(source).readAsString();
    final parent = p.dirname(source);
    final stem = FolderOperations.validateName(
      p.basenameWithoutExtension(source),
    );
    final inPlace = await DocumentWorkspace.isWorkspace(source);
    final directory = inPlace ? parent : p.join(parent, stem);
    if (!inPlace) {
      await for (final entry in Directory(parent).list(followLinks: false)) {
        if (p.basename(entry.path).toLowerCase() == stem.toLowerCase()) {
          throw const ResourceFailure.localized(
            AppMessage.theFolderAlreadyExistsChooseAnotherName,
          );
        }
      }
    }
    final assets = p.join(directory, 'assets');
    final issues = <WorkspaceIssue>[];
    final names = <String>{};
    String? oldManifest, oldMarker;
    if (inPlace) {
      final type = await FileSystemEntity.type(assets, followLinks: false);
      if (type != FileSystemEntityType.notFound &&
          type != FileSystemEntityType.directory) {
        throw const ResourceFailure.localized(
          AppMessage.folderInvalidDestination,
        );
      }
      if (type == FileSystemEntityType.directory) {
        await for (final entry in Directory(assets).list(followLinks: false)) {
          names.add(p.basename(entry.path).toLowerCase());
        }
      }
      oldManifest = await _optionalText(
        p.join(assets, DocumentWorkspace.manifestName),
      );
      oldMarker = await _optionalText(
        p.join(directory, DocumentWorkspace.markerName),
      );
      if (oldMarker != null) {
        final data = jsonDecode(oldMarker);
        if (data is! Map ||
            data['schema'] != 1 ||
            data['document'] != p.basename(source)) {
          throw const ResourceFailure.localized(
            AppMessage.folderInvalidDestination,
          );
        }
      }
      if (oldManifest != null) {
        try {
          final data = jsonDecode(oldManifest);
          if (data is! Map ||
              data['schema'] != 1 ||
              data['owner'] != p.basename(source) ||
              data['files'] is! Map) {
            throw const FormatException();
          }
        } catch (_) {
          throw const ResourceFailure.localized(
            AppMessage.folderInvalidDestination,
          );
        }
      }
    }
    final links = await _workspaceLinks(original);
    if (links.length > 50000) {
      throw const ResourceFailure.localized(AppMessage.folderTooLarge);
    }
    final mappings = <String, String>{
      source: p.join(directory, p.basename(source)),
    };
    final fingerprints = <String, String>{};
    final files = <WorkspaceFile>[];
    final byHash = <String, String>{};
    final byPath = <String, String>{};
    var count = 0, bytes = 0;
    final locals = <String>{};
    for (final link in links) {
      final path = folderLocalTarget(link.source, source);
      if (path != null && !p.equals(path, source)) locals.add(path);
    }
    // Prefer already-contained files when the same content is referenced elsewhere.
    final ordered = locals.toList()
      ..sort((a, b) {
        final x = p.isWithin(assets, a), y = p.isWithin(assets, b);
        return x == y
            ? a.compareTo(b)
            : x
            ? -1
            : 1;
      });
    for (final path in ordered) {
      cancellation?.check();
      try {
        final selected = relocated[path] ?? path;
        final type = await FileSystemEntity.type(selected);
        if (type == FileSystemEntityType.notFound) {
          throw FileSystemException('Resource not found', selected);
        }
        final isDocument = [
          '.md',
          '.markdown',
        ].contains(p.extension(selected).toLowerCase());
        if (type == FileSystemEntityType.directory || isDocument) {
          if (selected != path) mappings[path] = selected;
          continue;
        }
        if (type != FileSystemEntityType.file) {
          throw FileSystemException('Unsupported resource', selected);
        }
        count += links
            .where((link) => folderLocalTarget(link.source, source) == path)
            .length;
        final canonical = await File(selected).resolveSymbolicLinks();
        final previous = byPath[canonical];
        if (previous != null) {
          mappings[path] = previous;
          continue;
        }
        final size = await File(canonical).length();
        bytes += size;
        if (files.length >= 1000 ||
            size > 64 * 1024 * 1024 ||
            bytes > 256 * 1024 * 1024) {
          throw const ResourceFailure.localized(AppMessage.folderTooLarge);
        }
        final digest = await _workspaceDigest(canonical, cancellation);
        fingerprints[canonical] = digest;
        final duplicate = byHash[digest];
        if (duplicate != null) {
          mappings[path] = duplicate;
          byPath[canonical] = duplicate;
          continue;
        }
        final contained =
            inPlace &&
            p.equals(p.dirname(path), assets) &&
            await FileSystemEntity.type(path, followLinks: false) ==
                FileSystemEntityType.file;
        var name = _resourceName(p.basename(selected));
        if (!contained) {
          final base = p.basenameWithoutExtension(name),
              extension = p.extension(name);
          var index = 2;
          while (names.contains(name.toLowerCase())) {
            name = '$base-${index++}$extension';
          }
        } else {
          name = p.basename(path);
        }
        names.add(name.toLowerCase());
        final destination = p.join(assets, name);
        mappings[path] = destination;
        byPath[canonical] = destination;
        byHash[digest] = destination;
        files.add((
          source: canonical,
          name: name,
          digest: digest,
          size: size,
          copy: !contained,
        ));
      } on ResourceCancelled {
        rethrow;
      } catch (error) {
        issues.add(WorkspaceIssue(path, error));
      }
    }
    for (final reference in folderLocalHtmlReferences(original, source)) {
      issues.add(
        WorkspaceIssue(
          reference,
          const ResourceFailure.localized(
            AppMessage.folderUnsupportedReferences,
          ),
          canLocate: false,
        ),
      );
    }
    var text = original;
    try {
      text = await _rewriteWorkspace(
        original,
        source,
        p.join(directory, p.basename(source)),
        mappings,
      );
    } catch (error) {
      issues.add(WorkspaceIssue(source, error, canLocate: false));
    }
    cancellation?.check();
    return WorkspacePlan._(
      source,
      directory,
      original,
      text,
      files,
      fingerprints,
      issues,
      count,
      oldManifest,
      oldMarker,
    );
  }

  late final _oldLinks = folderLinks(original);
  late final _newLinks = folderLinks(text);
  int mapOffset(int offset) {
    if (_oldLinks.length != _newLinks.length) {
      return offset.clamp(0, text.length);
    }
    var delta = 0;
    for (var i = 0; i < _oldLinks.length; i++) {
      final old = _oldLinks[i], next = _newLinks[i];
      if (old.start < 0 || next.start < 0) continue;
      if (offset < old.start) break;
      if (offset <= old.end) {
        return (next.start +
                (offset - old.start).clamp(0, next.end - next.start))
            .clamp(0, text.length);
      }
      delta = next.end - old.end;
    }
    return (offset + delta).clamp(0, text.length);
  }

  Future<void> validate(ResourceCancellation? cancellation) async {
    if (issues.isNotEmpty) throw StateError('Resolve workspace issues first');
    cancellation?.check();
    if (await FileSystemEntity.type(source, followLinks: false) !=
            FileSystemEntityType.file ||
        await File(source).readAsString() != original) {
      throw ResourceConflict();
    }
    for (final entry in fingerprints.entries) {
      if (await _workspaceDigest(entry.key, cancellation) != entry.value) {
        throw ResourceConflict();
      }
    }
    if (!inPlace &&
        await FileSystemEntity.type(directory, followLinks: false) !=
            FileSystemEntityType.notFound) {
      throw const ResourceFailure.localized(
        AppMessage.theFolderAlreadyExistsChooseAnotherName,
      );
    }
    if (inPlace &&
        (await _optionalText(p.join(assets, DocumentWorkspace.manifestName)) !=
                oldManifest ||
            await _optionalText(
                  p.join(directory, DocumentWorkspace.markerName),
                ) !=
                oldMarker)) {
      throw ResourceConflict();
    }
  }

  Future<void> commit(
    DocumentResourceService resources, {
    ResourceCancellation? cancellation,
    Future<void> Function()? afterPublish,
  }) => inPlace
      ? _commitInPlace(resources, cancellation, afterPublish)
      : _commitNew(resources, cancellation, afterPublish);
}

Future<String?> _optionalText(String path) async {
  final type = await FileSystemEntity.type(path, followLinks: false);
  if (type == FileSystemEntityType.notFound) return null;
  if (type != FileSystemEntityType.file) {
    throw FileSystemException('Metadata is not a regular file', path);
  }
  return File(path).readAsString();
}

Future<String> _workspaceDigest(
  String path,
  ResourceCancellation? cancellation,
) async =>
    (await sha256
            .bind(
              File(path).openRead().map((bytes) {
                cancellation?.check();
                return bytes;
              }),
            )
            .first)
        .toString();
Future<List<FolderLink>> _workspaceLinks(String text) =>
    Isolate.run(() => folderLinks(text));
Future<String> _rewriteWorkspace(
  String text,
  String source,
  String target,
  Map<String, String> mappings,
) => Isolate.run(
  () => rewriteFolderLinks(
    text,
    source,
    target,
    (path) => mappings[path] ?? path,
    relativeTargets: mappings.keys.toSet(),
  ),
);
String _resourceName(String input) {
  var name = input
      .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f]'), '_')
      .replaceAll(RegExp(r'^[. ]+|[. ]+$'), '');
  if (name.isEmpty) name = 'resource';
  if (RegExp(
    r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)',
    caseSensitive: false,
  ).hasMatch(name)) {
    name = '_$name';
  }
  while (utf8.encode(name).length > 200) {
    name = name.substring(0, name.length - 1);
  }
  return name;
}
