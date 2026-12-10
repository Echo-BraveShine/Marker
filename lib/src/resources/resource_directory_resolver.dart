import 'dart:io';
import 'package:path/path.dart' as p;
import '../l10n/message_catalog.dart';
import 'resource_asset_store.dart';
import 'resource_models.dart';
import '../folders/document_workspace.dart';

class ResourceDirectoryResolver {
  Future<Directory> resolve(String documentPath) async {
    if (await DocumentWorkspace.isManaged(documentPath)) {
      final directory = Directory(p.join(p.dirname(documentPath), 'assets'));
      await ResourceAssetStore.plainDirectory(directory);
      final record = await ResourceAssetStore.readManifest(directory);
      if (await directory.exists() &&
          record?['owner'] != p.basename(documentPath) &&
          !(await directory.list(followLinks: false).isEmpty)) {
        throw const ResourceFailure.localized(
          AppMessage.theResourceDirectoryIsNotARegularDirectory,
        );
      }
      return directory;
    }

    final directory = Directory(
      p.join(p.dirname(p.absolute(documentPath)), 'assets'),
    );
    await ResourceAssetStore.plainDirectory(directory);
    if (await directory.exists()) {
      final record = await ResourceAssetStore.readManifest(directory);
      if (record?['owner'] != p.basename(documentPath) &&
          !(await directory.list(followLinks: false).isEmpty)) {
        throw const ResourceFailure.localized(
          AppMessage.theResourceDirectoryIsNotARegularDirectory,
        );
      }
    }
    return directory;
  }
}
