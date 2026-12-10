import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme_provider.dart';
import 'workflow_preferences.dart';

/// A derived layout value, not a second writable copy of sidebar preferences.
final sidebarExpandedProvider = Provider<bool>(
  (ref) =>
      !ref.watch(workflowPreferencesProvider.select((s) => s.writing)) &&
      ref.watch(themeProvider.select((s) => s.sidebarExpanded)),
);
