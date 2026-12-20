import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/core/user_session/preference.provider.dart';
import 'package:datarunmobile/features/data_instance/application/models.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'table.providers.g.dart';

@riverpod
class DataInstanceFilter extends _$DataInstanceFilter {
  @override
  /// [recordIds], when given, keeps the table on those records whatever
  /// else the person filters: the records behind a summary row.
  SubmissionsFilter build({
    required String formId,
    String? assignmentId,
    ISet<String>? recordIds,
  }) {
    ref.onDispose(() {
      logDebug('DataInstanceFilter disposed');
    });
    return SubmissionsFilter(
        formId: formId, assignmentId: assignmentId, recordIds: recordIds);
  }

  void toggleSyncStatus(InstanceSyncStatus? status) {
    if (status == null) {
      // clear all selected statuses
      state = state.copyWith(syncStates: {});
      return;
    }

    final newSet = {...state.syncStates};
    if (newSet.contains(status)) {
      newSet.remove(status);
    } else {
      newSet.add(status);
    }

    state = state.copyWith(syncStates: newSet);
  }

  void toggleDateBand(DateFilterBand? band) {
    state = state.toggleDateBand(band);
  }

  /// Shows, with the given records, those made from [since] on: a record
  /// added from their table. The first instant holds.
  void showAddedSince(DateTime since) {
    if (state.addedSince != null) return;
    state = state.copyWith(addedSince: since);
  }

  void toggleIncludeDeleted(bool? value) {
    state = state.copyWith(includeDeleted: value ?? false);
  }

  void clear() {
    state = SubmissionsFilter(
        formId: state.formId,
        assignmentId: state.assignmentId,
        recordIds: state.recordIds,
        addedSince: state.addedSince);
  }
}

@riverpod
class TableAppearanceController extends _$TableAppearanceController {
  @override
  TableAppearance build() {
    final compactTableView =
        ref.watch(preferenceProvider(Preference.compactTableView));
    final upwardDirectionOfSpeedDial =
        ref.watch(preferenceProvider(Preference.upwardDirectionOfSpeedDial)) ??
            false;
    final fixedActionColumns =
        ref.watch(preferenceProvider(Preference.fixedActionColumns));

    return TableAppearance(
        fixedActionColumns: fixedActionColumns,
        compact: compactTableView,
        upwardDirectionOfSpeedDial: upwardDirectionOfSpeedDial);
  }

  void toggleCompact(bool? value) {
    // it will invalidate and update this notifier
    ref
        .read(preferenceProvider(Preference.compactTableView).notifier)
        .update(value ?? false);
  }

  void toggleDirectionOfSpeedDial(bool? value) {
    // it will invalidate and update this notifier
    ref
        .read(
            preferenceProvider(Preference.upwardDirectionOfSpeedDial).notifier)
        .update(value);
  }

  void toggleFixedActionColumns(bool? value) {
    // it will invalidate and update this notifier
    ref
        .read(preferenceProvider(Preference.fixedActionColumns).notifier)
        .update(value);
  }
}
