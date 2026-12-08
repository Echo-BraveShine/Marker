import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../export/export_style.dart';
part 'workflow_preferences.freezed.dart';

@freezed
abstract class WorkflowPreferences with _$WorkflowPreferences {
  const factory WorkflowPreferences({
    @Default(false) bool writing,
    @Default(true) bool smartTyping,
    @Default(false) bool typewriter,
    @Default(false) bool paragraphFocus,
    @Default(false) bool compressImports,
    @Default(1920) int maxImageSide,
    @Default(82) int imageQuality,
    @Default(ExportStyle.standard) ExportStyle exportStyle,
  }) = _WorkflowPreferences;
}

final workflowPreferencesProvider =
    NotifierProvider<WorkflowPreferencesController, WorkflowPreferences>(
      WorkflowPreferencesController.new,
    );

class WorkflowPreferencesController extends Notifier<WorkflowPreferences> {
  late Future<void> ready;
  Future<void> _writes = Future.value();
  int _revision = 0;
  @override
  WorkflowPreferences build() {
    final revision = _revision;
    ready = Future.microtask(() async {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || revision != _revision) return;
      try {
        final data =
            jsonDecode(prefs.getString('workflowPreferences') ?? '{}') as Map;
        state = WorkflowPreferences(
          smartTyping: data['smartTyping'] != false,
          typewriter: data['typewriter'] == true,
          paragraphFocus: data['paragraphFocus'] == true,
          compressImports: data['compressImports'] == true,
          maxImageSide: ((data['maxImageSide'] as num?)?.toInt() ?? 1920).clamp(
            640,
            4096,
          ),
          imageQuality: ((data['imageQuality'] as num?)?.toInt() ?? 82).clamp(
            40,
            100,
          ),
          exportStyle: ExportStyle.values.firstWhere(
            (s) => s.name == data['exportStyle'],
            orElse: () => ExportStyle.standard,
          ),
        );
      } catch (_) {
        /* Keep usable defaults if old preferences are corrupt. */
      }
    });
    return const WorkflowPreferences();
  }

  Future<void> update(
    WorkflowPreferences Function(WorkflowPreferences) change,
  ) {
    _revision++;
    state = change(state);
    final snapshot = state;
    return _writes = _writes.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'workflowPreferences',
        jsonEncode({
          'smartTyping': snapshot.smartTyping,
          'typewriter': snapshot.typewriter,
          'paragraphFocus': snapshot.paragraphFocus,
          'compressImports': snapshot.compressImports,
          'maxImageSide': snapshot.maxImageSide,
          'imageQuality': snapshot.imageQuality,
          'exportStyle': snapshot.exportStyle.name,
        }),
      );
    });
  }
}
