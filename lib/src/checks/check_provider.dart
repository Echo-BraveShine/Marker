import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'document_check.dart';
part 'check_provider.freezed.dart';

@freezed
abstract class DocumentCheckState with _$DocumentCheckState {
  const factory DocumentCheckState({
    @Default(false) bool busy,
    CheckReport? report,
    @Default(false) bool failed,
    @Default(false) bool cancelled,
  }) = _DocumentCheckState;
}

final documentCheckerProvider = Provider((ref) => const DocumentChecker());
final documentCheckProvider =
    NotifierProvider.autoDispose<DocumentCheckController, DocumentCheckState>(
      DocumentCheckController.new,
    );

class DocumentCheckController extends Notifier<DocumentCheckState> {
  var _epoch = 0;
  @override
  DocumentCheckState build() {
    ref.onDispose(() => _epoch++);
    return const DocumentCheckState();
  }

  void cancel() {
    _epoch++;
    state = state.copyWith(busy: false, cancelled: true);
  }

  Future<void> scan(CheckRequest request) async {
    final epoch = ++_epoch;
    state = state.copyWith(busy: true, failed: false, cancelled: false);
    try {
      final report = await ref
          .read(documentCheckerProvider)
          .scan(request, cancelled: () => !ref.mounted || epoch != _epoch);
      if (ref.mounted && epoch == _epoch) {
        state = DocumentCheckState(report: report);
      }
    } on CheckCancelled {
      /* Closing and cancelling keep the previous results. */
    } catch (_) {
      if (ref.mounted && epoch == _epoch) {
        state = state.copyWith(busy: false, failed: true);
      }
    }
  }
}
