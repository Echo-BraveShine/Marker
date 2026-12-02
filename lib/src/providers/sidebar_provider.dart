import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The primary sidebar panels are mutually exclusive. Folder/list selection is
/// remembered separately inside the files panel.
enum SidebarSection { files, resources, outline }

final sidebarSectionProvider =
    NotifierProvider<SidebarSelection, SidebarSection>(SidebarSelection.new);

class SidebarSelection extends Notifier<SidebarSection> {
  @override
  SidebarSection build() => SidebarSection.files;
  void select(SidebarSection section) => state = section;
}
