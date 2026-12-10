import 'package:freezed_annotation/freezed_annotation.dart';
part 'workspace_state.freezed.dart';

@freezed
abstract class OpenDocument with _$OpenDocument {
  const OpenDocument._();
  const factory OpenDocument({
    required String id,
    String? path,
    required String text,
    required String saved,
    @Default(0) int lastEdited,
  }) = _OpenDocument;
  bool get dirty => text != saved;
  String get name => path?.split(RegExp(r'[/\\]')).last ?? 'Untitled.md';
}

@freezed
abstract class WorkspaceState with _$WorkspaceState {
  const factory WorkspaceState({
    @Default([]) List<OpenDocument> documents,
    String? activeId,
  }) = _WorkspaceState;
}
