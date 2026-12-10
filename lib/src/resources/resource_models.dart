import 'dart:typed_data';
import '../l10n/message_catalog.dart';
import 'resource_references.dart';

const resourceMaxImageBytes = 50 * 1024 * 1024;

class ResourceCancelled implements Exception {}

class ResourceConflict implements Exception {}

class ResourceFailure implements Exception {
  const ResourceFailure(String zh, String en)
    : _zh = zh,
      _en = en,
      _message = null,
      _arguments = const {};
  const ResourceFailure.localized(this._message, [this._arguments = const {}])
    : _zh = null,
      _en = null;
  final String? _zh, _en;
  final AppMessage? _message;
  final Map<String, Object?> _arguments;
  String get zh =>
      _message == null ? _zh! : localizedMessage('zh', _message, _arguments);
  String get en =>
      _message == null ? _en! : localizedMessage('en', _message, _arguments);
  String localize(String languageCode) => _message == null
      ? (normalizeLanguageTag(languageCode).startsWith('zh') ? _zh! : _en!)
      : localizedMessage(languageCode, _message, _arguments);
  ResourceIssue toIssue(String source) => _message != null
      ? ResourceIssue.localized(source, _message, _arguments)
      : ResourceIssue.localized(source, AppMessage.cannotReadOrCopyImage);
  @override
  String toString() => en;
}

class ResourceCancellation {
  bool _cancelled = false;
  final _listeners = <void Function()>[];
  bool get cancelled => _cancelled;
  set cancelled(bool value) {
    if (_cancelled || !value) return;
    _cancelled = true;
    for (final listener in _listeners.toList()) {
      listener();
    }
  }

  void listen(void Function() listener) {
    _listeners.add(listener);
    if (_cancelled) listener();
  }

  void unlisten(void Function() listener) => _listeners.remove(listener);
  void check() {
    if (_cancelled) throw ResourceCancelled();
  }
}

class ResourceProgress {
  const ResourceProgress(this.done, this.total, this.name);
  final int done, total;
  final String name;
}

class ResourceInput {
  const ResourceInput({required this.name, this.path, this.bytes});
  final String name;
  final String? path;
  final Uint8List? bytes;
}

class ManagedImage {
  const ManagedImage(this.path, this.reference, this.name, this.created);
  final String path, reference, name;
  final bool created;
}

enum ResourceAvailability { local, remote, missing, denied, unsupported }

class ResourceItem {
  const ResourceItem(
    this.source,
    this.alt,
    this.availability, {
    this.path,
    this.size = 0,
    this.managed = false,
    this.referenceStart,
    this.referenceEnd,
    this.referenceTitle,
    this.occurrence = 1,
    this.occurrences = 1,
  });
  final int? referenceStart, referenceEnd;
  final String? referenceTitle;
  final int occurrence, occurrences;
  String get occurrenceKey =>
      occurrence == 1 ? source : '$source@reference-$referenceStart';
  final String source, alt;
  final ResourceAvailability availability;
  final String? path;
  final int size;
  final bool managed;
}

class ResourceInventory {
  const ResourceInventory(this.items, this.unsupported, {this.references});
  final List<ImageReference>? references;
  final List<ResourceItem> items;
  final List<String> unsupported;
  int get totalBytes => items.fold(0, (sum, item) => sum + item.size);
  List<ResourceItem> get unresolved => items
      .where(
        (i) => ![
          ResourceAvailability.local,
          ResourceAvailability.remote,
        ].contains(i.availability),
      )
      .toList();
}

class ResourceIssue {
  const ResourceIssue(this.source, String reason, {String? chinese})
    : _reason = reason,
      // Keep the existing public named parameter for older callers.
      // ignore: prefer_initializing_formals
      _chinese = chinese,
      _message = null,
      _arguments = const {};
  const ResourceIssue.localized(
    this.source,
    this._message, [
    this._arguments = const {},
  ]) : _reason = '',
       _chinese = null;
  final String source;
  final String _reason;
  final String? _chinese;
  final AppMessage? _message;
  final Map<String, Object?> _arguments;
  String get reason =>
      _message == null ? _reason : localizedMessage('en', _message, _arguments);
  String? get chinese => _message == null
      ? _chinese
      : localizedMessage('zh-Hans', _message, _arguments);
  String localize(String languageTag) => _message != null
      ? localizedMessage(languageTag, _message, _arguments)
      : (normalizeLanguageTag(languageTag).startsWith('zh')
            ? chinese ?? reason
            : reason);
}

class ResourceIncomplete extends ResourceFailure {
  ResourceIncomplete(this.issues)
    : super(
        '部分图片无法复制，原文件保持不变。',
        'Some images could not be copied. Original files were kept.',
      );
  final List<ResourceIssue> issues;
}

class ResourceResult {
  const ResourceResult(this.text, this.images, this.issues);
  final String text;
  final List<ManagedImage> images;
  final List<ResourceIssue> issues;
}

class ResourceDraft {
  const ResourceDraft(this.path, this.text);
  final String? path;
  final String text;
}

class UnusedResource {
  const UnusedResource(this.path, this.name, this.size, this.digest);
  final String path, name, digest;
  final int size;
}
