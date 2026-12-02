import '../resources/resource_service.dart' show resourceImageExtensions;
import 'dart:io';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../mobile/mobile_path_restore.dart';
import 'package:shared_preferences/shared_preferences.dart';

final folderRootProvider = AsyncNotifierProvider<FolderRoot, String?>(
  FolderRoot.new,
);

class FolderRoot extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('folderWorkspaceInternal') == true) {
      final current = await ref.watch(mobileDocumentsRootProvider);
      if (current == null) return prefs.getString('folderWorkspaceRoot');
      final relative = prefs.getString('folderWorkspaceRelativeRoot') ?? '.';
      if (p.isAbsolute(relative)) return null;
      final restored = p.normalize(p.join(current, relative));
      return p.equals(current, restored) || p.isWithin(current, restored)
          ? restored
          : null;
    }
    return prefs.getString('folderWorkspaceRoot');
  }

  Future<void> open(String path, {bool internal = false}) async {
    final root = p.normalize(p.absolute(path));
    final mobileRoot = internal
        ? await ref.read(mobileDocumentsRootProvider)
        : null;
    if (internal &&
        (mobileRoot == null ||
            !(p.equals(mobileRoot, root) || p.isWithin(mobileRoot, root)))) {
      throw FileSystemException('Folder is outside app documents', root);
    }
    // Retain an unavailable restored root so users can reconnect it explicitly.
    await Directory(root).list(followLinks: false).take(1).drain<void>();
    await (await SharedPreferences.getInstance()).setString(
      'folderWorkspaceRoot',
      root,
    );
    await (await SharedPreferences.getInstance()).setBool(
      'folderWorkspaceInternal',
      internal,
    );
    final prefs = await SharedPreferences.getInstance();
    if (mobileRoot != null) {
      await prefs.setString(
        'folderWorkspaceRelativeRoot',
        p.relative(root, from: mobileRoot),
      );
    } else {
      await prefs.remove('folderWorkspaceRelativeRoot');
    }
    ref.read(folderTargetProvider.notifier).select(root);
    state = AsyncData(root);
  }

  Future<void> close() async {
    await (await SharedPreferences.getInstance()).remove('folderWorkspaceRoot');
    await (await SharedPreferences.getInstance()).remove(
      'folderWorkspaceInternal',
    );
    await (await SharedPreferences.getInstance()).remove(
      'folderWorkspaceRelativeRoot',
    );
    ref.read(folderTargetProvider.notifier).select(null);
    state = const AsyncData(null);
  }
}

final folderEntriesProvider = FutureProvider.autoDispose
    .family<List<FileSystemEntity>, String>((ref, path) async {
      StreamSubscription<FileSystemEvent>? subscription;
      Timer? debounce;
      ref.onDispose(() {
        debounce?.cancel();
        unawaited(subscription?.cancel());
      });
      // Watch before listing so a change during the scan cannot be missed.
      try {
        subscription = Directory(path).watch().listen(
          (_) {
            debounce?.cancel();
            debounce = Timer(const Duration(milliseconds: 250), () {
              if (ref.mounted) ref.invalidateSelf();
            });
          },
          onError: (Object _) {
            // Some providers do not support native watching; manual refresh
            // remains available, without repeatedly retrying an invalid path.
          },
        );
      } on FileSystemException {
        // Listing below reports missing paths/access failures to the UI.
      }
      return readFolderEntries(path);
    });

bool isWorkspaceImage(String path) => resourceImageExtensions.contains(
  p.extension(path).toLowerCase().replaceFirst('.', ''),
);

Future<List<FileSystemEntity>> readFolderEntries(String path) async {
  final entries = await Directory(path).list(followLinks: false).where((entry) {
    if (p.basename(entry.path).startsWith('.')) return false;
    return entry is Directory ||
        entry is File &&
            {
              '.md',
              '.markdown',
            }.contains(p.extension(entry.path).toLowerCase()) ||
        entry is File && isWorkspaceImage(entry.path);
  }).toList();
  entries.sort((a, b) {
    if ((a is Directory) != (b is Directory)) return a is Directory ? -1 : 1;
    return _naturalCompare(p.basename(a.path), p.basename(b.path));
  });
  return entries;
}

int _naturalCompare(String a, String b) {
  final tokens = RegExp(r'\d+|\D+');
  final left = tokens.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final right = tokens.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final x = BigInt.tryParse(left[i]), y = BigInt.tryParse(right[i]);
    final result = x != null && y != null
        ? x.compareTo(y)
        : left[i].compareTo(right[i]);
    if (result != 0) return result;
  }
  final result = left.length.compareTo(right.length);
  return result != 0 ? result : a.compareTo(b);
}

final folderTreeVisibleProvider = NotifierProvider<FolderTreeVisible, bool>(
  FolderTreeVisible.new,
);

class FolderTreeVisible extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle() => state = !state;
  void show() => state = true;
  void hide() => state = false;
}

final folderTargetProvider = NotifierProvider<FolderTarget, String?>(
  FolderTarget.new,
);

class FolderTarget extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? path) => state = path;
}

final folderTreeRevisionProvider = NotifierProvider<FolderTreeRevision, int>(
  FolderTreeRevision.new,
);

class FolderTreeRevision extends Notifier<int> {
  @override
  int build() => 0;
  void refresh() => state++;
}
