import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SettingsSection { general, editor, shortcuts, about }

final settingsSectionProvider =
    NotifierProvider<SettingsNavigation, SettingsSection>(
      SettingsNavigation.new,
    );

/// Session-only navigation, independent of document text and editor layout.
class SettingsNavigation extends Notifier<SettingsSection> {
  @override
  SettingsSection build() => SettingsSection.general;
  void select(SettingsSection section) => state = section;
}
