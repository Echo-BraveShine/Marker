import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'editor_provider.dart';

/// Document/workflow dependencies only. Cursor and settings navigation are local
/// consumers and must not invalidate the entire editor/preview workbench.
typedef WorkbenchEditorView = ({
  String markdown,
  String saved,
  String? path,
  bool restoring,
  bool busy,
});

final workbenchEditorProvider = Provider<WorkbenchEditorView>((ref) {
  return ref.watch(
    editorProvider.select(
      (state) => (
        markdown: state.markdown,
        saved: state.saved,
        path: state.path,
        restoring: state.restoring,
        busy: state.busy,
      ),
    ),
  );
});
