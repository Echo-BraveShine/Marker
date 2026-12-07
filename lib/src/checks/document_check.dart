import 'dart:io';
import 'package:path/path.dart' as p;
import '../folders/folder_links.dart';
import '../resources/resource_service.dart';
import '../l10n/message_catalog.dart';
import 'check_syntax.dart';
import '../outline/heading_anchors.dart';

enum CheckSeverity { error, warning, uncertain }

class CheckDocument {
  const CheckDocument(this.key, this.name, this.text, this.path);
  final String key, name, text;
  final String? path;
}

class CheckIssue {
  const CheckIssue(
    this.document,
    this.message,
    this.start,
    this.end, {
    this.value = '',
    this.severity = CheckSeverity.error,
    this.repairable = false,
    this.accessDirectory,
  });
  final CheckDocument document;
  final AppMessage message;
  final int start, end;
  final String value;
  final CheckSeverity severity;
  final bool repairable;
  final String? accessDirectory;
  int get line =>
      '\n'
          .allMatches(
            document.text.substring(0, start.clamp(0, document.text.length)),
          )
          .length +
      1;
}

class CheckRequest {
  const CheckRequest({
    required this.documents,
    this.root,
    this.buffers = const [],
    this.paths = const [],
  });
  final List<CheckDocument> documents, buffers;
  final List<String> paths;
  final String? root;
}

class CheckReport {
  const CheckReport(this.issues, this.documents, [this.buffers = const []]);
  final List<CheckIssue> issues;
  final List<CheckDocument> documents, buffers;
}

class CheckCancelled implements Exception {}

class _CheckLimit implements Exception {}

/// Read-only inspection: never downloads URLs, follows directory symlinks or
/// modifies disk. Open editor buffers always win over their disk counterparts.
class DocumentChecker {
  const DocumentChecker();
  static const maxFiles = 1000, maxBytes = 16 * 1024 * 1024;
  Future<CheckReport> scan(
    CheckRequest request, {
    bool Function()? cancelled,
  }) async {
    void guard() {
      if (cancelled?.call() ?? false) throw CheckCancelled();
    }

    final documents = <String, CheckDocument>{};
    final issues = <CheckIssue>[];
    final cache = <String, Future<CheckSyntax>>{};
    var bytes = 0,
        loadedBytes = request.documents.fold<int>(
          0,
          (sum, d) => sum + d.text.length * 2,
        ),
        entries = 0;
    String key(String path) {
      final normalized = p.normalize(p.absolute(path));
      return Platform.isWindows ? normalized.toLowerCase() : normalized;
    }

    final buffers = <String, CheckDocument>{
      for (final d in request.buffers)
        if (d.path != null) key(d.path!): d,
    };
    if (request.documents.length > maxFiles) {
      issues.add(
        CheckIssue(
          request.documents.first,
          AppMessage.checkLimit,
          0,
          0,
          severity: CheckSeverity.uncertain,
        ),
      );
    }
    for (final d in request.documents.take(maxFiles)) {
      documents[d.path == null ? d.key : key(d.path!)] = d.path == null
          ? d
          : (buffers[key(d.path!)] ?? d);
    }
    bool denied(FileSystemException error) =>
        [1, 5, 13].contains(error.osError?.errorCode);
    Future<void> read(String path) async {
      guard();
      final id = key(path);
      if (documents.containsKey(id)) return;
      if (buffers.containsKey(id)) {
        documents[id] = buffers[id]!;
        return;
      }
      final placeholder = CheckDocument(id, p.basename(path), '', path);
      try {
        final length = await File(path).length();
        if (length > maxBytes || loadedBytes + length > 64 * 1024 * 1024) {
          throw _CheckLimit();
        }
        loadedBytes += length;
        documents[id] = CheckDocument(
          id,
          p.basename(path),
          await File(path).readAsString(),
          path,
        );
      } on FileSystemException catch (error) {
        issues.add(
          CheckIssue(
            placeholder,
            AppMessage.checkCannotRead,
            0,
            0,
            value: path,
            accessDirectory: denied(error) ? p.dirname(path) : null,
            severity: CheckSeverity.uncertain,
          ),
        );
      } on _CheckLimit {
        rethrow;
      } on FormatException {
        issues.add(
          CheckIssue(
            placeholder,
            AppMessage.checkCannotRead,
            0,
            0,
            value: path,
            severity: CheckSeverity.uncertain,
          ),
        );
      }
    }

    for (final path in request.paths.take(maxFiles)) {
      try {
        await read(path);
      } on _CheckLimit {
        issues.add(
          CheckIssue(
            CheckDocument(path, p.basename(path), '', path),
            AppMessage.checkLimit,
            0,
            0,
            severity: CheckSeverity.uncertain,
          ),
        );
        break;
      }
    }
    Future<void> walk(String directory, [int depth = 0]) async {
      if (depth > 32) throw _CheckLimit();
      guard();
      try {
        await for (final entry in Directory(
          directory,
        ).list(followLinks: false)) {
          guard();
          if (++entries > 20000) throw _CheckLimit();
          if (p.basename(entry.path).startsWith('.')) continue;
          if (entry is Directory) {
            await walk(entry.path, depth + 1);
          } else if (entry is File &&
              [
                '.md',
                '.markdown',
              ].contains(p.extension(entry.path).toLowerCase())) {
            if (documents.length >= maxFiles) throw _CheckLimit();
            await read(entry.path);
          }
        }
      } on FileSystemException catch (error) {
        issues.add(
          CheckIssue(
            CheckDocument(directory, p.basename(directory), '', directory),
            AppMessage.checkCannotRead,
            0,
            0,
            value: directory,
            accessDirectory: denied(error) ? directory : null,
            severity: CheckSeverity.uncertain,
          ),
        );
      }
    }

    if (request.root != null) {
      try {
        await walk(request.root!);
      } on _CheckLimit {
        issues.add(
          CheckIssue(
            CheckDocument(request.root!, p.basename(request.root!), '', null),
            AppMessage.checkLimit,
            0,
            0,
            severity: CheckSeverity.uncertain,
          ),
        );
      }
    }
    final targets = <String, Future<CheckDocument>>{};
    Future<CheckDocument> targetDocument(String target) =>
        targets.putIfAbsent(key(target), () async {
          guard();
          final length = await File(target).length();
          if (length > maxBytes ||
              loadedBytes + length > 64 * 1024 * 1024 ||
              targets.length > maxFiles) {
            throw _CheckLimit();
          }
          loadedBytes += length;
          return CheckDocument(
            target,
            p.basename(target),
            await File(target).readAsString(),
            target,
          );
        });
    var parsedBytes = 0;
    Future<CheckSyntax> syntax(CheckDocument d) =>
        cache.putIfAbsent(d.path == null ? d.key : key(d.path!), () {
          final size = d.text.length * 2;
          parsedBytes += size;
          if (size > maxBytes || parsedBytes > 64 * 1024 * 1024) {
            return Future.error(_CheckLimit());
          }
          return analyzeCheckSource(d.text);
        });
    for (final document in documents.values.toList()) {
      guard();
      bytes += document.text.length * 2;
      if (document.text.length * 2 > maxBytes || bytes > 64 * 1024 * 1024) {
        issues.add(
          CheckIssue(
            document,
            AppMessage.checkLimit,
            0,
            0,
            severity: CheckSeverity.uncertain,
          ),
        );
        continue;
      }
      CheckSyntax parsed;
      try {
        parsed = await syntax(document);
      } on _CheckLimit {
        issues.add(
          CheckIssue(
            document,
            AppMessage.checkLimit,
            0,
            0,
            severity: CheckSeverity.uncertain,
          ),
        );
        continue;
      }
      guard();
      for (final issue in parsed.issues) {
        issues.add(
          CheckIssue(
            document,
            issue.message,
            issue.start,
            issue.end,
            value: issue.value,
            severity: issue.warning
                ? CheckSeverity.warning
                : CheckSeverity.error,
          ),
        );
      }
      for (final link in parsed.links) {
        guard();
        if (link.start < 0) continue;
        Uri uri;
        try {
          uri = resolveResourceUri(
            link.source,
            document.path,
            preserveDecorations: true,
          );
        } catch (_) {
          continue;
        }
        final fragment = decodeHeadingFragment(uri.fragment);
        if (link.source.startsWith('#')) {
          if (fragment.isNotEmpty && !parsed.anchors.contains(fragment)) {
            issues.add(
              CheckIssue(
                document,
                AppMessage.checkMissingAnchor,
                link.start,
                link.end,
                value: fragment,
              ),
            );
          }
          continue;
        }
        if (document.path == null &&
            !uri.hasScheme &&
            !link.source.startsWith('//') &&
            !p.isAbsolute(link.source) &&
            !link.source.startsWith('file:')) {
          issues.add(
            CheckIssue(
              document,
              AppMessage.checkNeedsLocation,
              link.start,
              link.end,
              value: link.source,
              severity: CheckSeverity.uncertain,
            ),
          );
          continue;
        }
        if (document.path == null &&
            !uri.hasScheme &&
            p.isAbsolute(link.source)) {
          uri = File(link.source).uri;
        }
        if (uri.scheme != 'file' || link.source.startsWith('//')) continue;
        final target = folderLocalTarget(
          link.source,
          document.path ?? p.join(Directory.current.path, 'Untitled.md'),
        );
        if (target == null) continue;
        final opened = buffers[key(target)] ?? documents[key(target)];
        try {
          if (opened == null) {
            final stat = await File(target).stat();
            if (stat.type == FileSystemEntityType.notFound) {
              await File(target).length();
            } else if (stat.type == FileSystemEntityType.file) {
              final handle = await File(target).open();
              try {
                await handle.read(1);
              } finally {
                await handle.close();
              }
            }
          }
        } on FileSystemException catch (error) {
          final missing = [2, 3].contains(error.osError?.errorCode);
          issues.add(
            CheckIssue(
              document,
              missing
                  ? AppMessage.checkMissingFile
                  : AppMessage.checkCannotRead,
              link.start,
              link.end,
              value: link.source,
              severity: missing ? CheckSeverity.error : CheckSeverity.uncertain,
              repairable: missing,
              accessDirectory: denied(error) ? p.dirname(target) : null,
            ),
          );
          continue;
        }
        if (fragment.isEmpty ||
            !['.md', '.markdown'].contains(p.extension(target).toLowerCase())) {
          continue;
        }
        try {
          final targetSource = opened ?? await targetDocument(target);
          final headings = await syntax(targetSource);
          guard();
          if (!headings.anchors.contains(fragment)) {
            issues.add(
              CheckIssue(
                document,
                AppMessage.checkMissingAnchor,
                link.start,
                link.end,
                value: fragment,
              ),
            );
          }
        } on FileSystemException {
          issues.add(
            CheckIssue(
              document,
              AppMessage.checkCannotRead,
              link.start,
              link.end,
              value: link.source,
              severity: CheckSeverity.uncertain,
            ),
          );
        } on _CheckLimit {
          issues.add(
            CheckIssue(
              document,
              AppMessage.checkLimit,
              link.start,
              link.end,
              value: link.source,
              severity: CheckSeverity.uncertain,
            ),
          );
        } on FormatException {
          issues.add(
            CheckIssue(
              document,
              AppMessage.checkCannotRead,
              link.start,
              link.end,
              value: link.source,
              severity: CheckSeverity.uncertain,
            ),
          );
        }
      }
    }
    guard();
    issues.sort((a, b) {
      final name = (a.document.path ?? a.document.key).compareTo(
        b.document.path ?? b.document.key,
      );
      return name == 0 ? a.start.compareTo(b.start) : name;
    });
    return CheckReport(
      List.unmodifiable(issues),
      List.unmodifiable(documents.values),
      List.unmodifiable(request.buffers),
    );
  }
}
