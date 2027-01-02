import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_result.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'table_controller.provider.g.dart';

@riverpod
class TableController extends _$TableController {
  SubmissionTableService get _service => appLocator<SubmissionTableService>();

  @override
  ISet<String> build({required String formId, String? assignmentId}) => ISet();

  void toggleSelection(String id) {
    state = state.contains(id) ? state.remove(id) : state.add(id);
  }

  void retainOnly(Iterable<String> ids) {
    state = state.removeWhere((id) => !ids.contains(id));
  }

  void clearSelection() {
    state = state.clear();
  }

  Future<bool> canDeleteSelectedItems() => _service.canDeleteLocalOnly(state);

  Future<LocalSubmissionDeletionResult> deleteSelectedItems() async {
    final selectedIds = state;
    final result = await _service.deleteLocalOnly(selectedIds);
    if (ref.mounted && result == LocalSubmissionDeletionResult.deleted) {
      clearSelection();
    }
    return result;
  }

  /// Sends the selected records that are ready (final, or failed before);
  /// drafts are never sent. Returns at once how many selected drafts the
  /// send leaves, so the person can be told, with the send still under way
  /// ([SelectionSend.upload]). With nothing to send and no draft selected it
  /// does nothing, and the selection stays.
  Future<SelectionSend?> syncSelectedFinalizedItems() async {
    final selectedIds = state;
    if (selectedIds.isEmpty) return null;
    final draftsNotSent = await _service.countDrafts(selectedIds);
    if (draftsNotSent == 0 &&
        (await _service.getSyncableIds(selectedIds)).isEmpty) {
      return null;
    }
    if (ref.mounted) clearSelection();
    return (
      draftsNotSent: draftsNotSent,
      upload: _service.sync(selectedIds),
    );
  }
}

/// A send of the selected records: how many selected drafts it leaves, and
/// its result to come.
typedef SelectionSend = ({
  int draftsNotSent,
  Future<SubmissionUploadResult> upload,
});

@riverpod
Future<ISet<String>> selectedFinalizedItem(Ref ref,
    {required String formId, String? assignmentId}) async {
  final selectedIds = ref.watch(tableControllerProvider(
    formId: formId,
    assignmentId: assignmentId,
  ));
  if (selectedIds.isEmpty) return const ISet.empty();
  final syncableIds =
      await appLocator<SubmissionTableService>().getSyncableIds(selectedIds);
  return ISet(syncableIds);
}
