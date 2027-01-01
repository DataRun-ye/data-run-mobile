import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/commons/custom_widgets/day_band_label.dart';
import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/commons/custom_widgets/status_badge.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/util/bidi_isolate.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/core/util/one_at_a_time.dart';
import 'package:datarunmobile/core/util/place_label.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/common_ui_element/common/app_colors.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/application/table_controller.provider.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_widget.dart';
import 'package:datarunmobile/features/data_instance/presentation/widgets/filter_bar.dart';
import 'package:datarunmobile/features/data_instance/presentation/widgets/filter_drawer.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/features/record_export/this_phone_menu.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:stacked_services/stacked_services.dart';

class TableScreen extends HookConsumerWidget {
  const TableScreen({
    super.key,
    required this.formId,
    this.assignmentId,
    this.recordIds,
    this.title,
    this.titlePlace,
    this.showOrgUnit = false,
    this.onAdd,
    this.now,
  });

  final String formId;
  final String? assignmentId;

  /// Only these records, when given: the records behind a summary row.
  final ISet<String>? recordIds;

  /// What the records have in common: the summary row's group, in plain
  /// text (a share writes it). Under the form's name, unless it is a place
  /// ([titlePlace]), which the place's own line names.
  final String? title;

  /// The place [title] names, when it names one: the summary row of a
  /// place.
  final String? titlePlace;

  /// A column names each record's place until the table has read its
  /// records; then whenever they span places.
  final bool showOrgUnit;

  /// For tests: a clock other than the phone's, the time each share is
  /// stamped with.
  final DateTime Function()? now;

  /// What "add" does on a table of given records, which has no assignment
  /// of its own: what the summary row they come from offers. None leaves
  /// "add" off, as before.
  final void Function(BuildContext context)? onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    // On an assignment, add only where its grant of the form lets the
    // person make a record, as the assignment list offers it; off until
    // read.
    final assignment = assignmentId;
    final canAdd = useFuture(useMemoized(
      () => assignment == null
          ? Future.value(false)
          : canAddRecord(appLocator<AppDatabase>(),
              assignmentId: assignment, formId: formId),
      [assignment, formId],
    )).data;
    final selected = ref.watch(tableControllerProvider(
      formId: formId,
      assignmentId: assignmentId,
    ));
    // The places of the records shown, from the table's last load: the
    // heading names the one place they are in, or says they span places.
    final places = useState<Set<String>?>(null);
    final shownPlaces = places.value;
    final db = appLocator<AppDatabase>();
    // The place named under the form: the assignment's, else the one
    // place every record shown is in.
    final onePlace = assignment == null && shownPlaces?.length == 1
        ? shownPlaces!.single
        : null;
    final place = useFuture(useMemoized(
      () => assignment != null
          ? RecordPlacement(db).placeLineOf(assignmentId: assignment).then(
              (line) => line == null
                  ? null
                  : (name: line.displayName, code: line.code))
          : onePlace != null
              ? _placeShown(db, onePlace)
              : Future<({String name, String? code})?>.value(),
      [assignment, onePlace],
    )).data;
    final filter = ref.watch(dataInstanceFilterProvider(
      formId: formId,
      assignmentId: assignmentId,
      recordIds: recordIds,
    ));
    // What the records shown are: their place, or every place; the summary
    // row's group when not a place; the day and the states filtered. The
    // place stays as written at its start, where the title finds it to draw
    // it as a place; each item after it is isolated, so that a Latin group
    // in Arabic, or an Arabic one in English, keeps its place in the line.
    final about = [
      if (assignment == null && (shownPlaces?.length ?? 0) > 1)
        S.of(context).allPlaces
      else if (place != null)
        placeShownOf(name: place.name, code: place.code),
      if (title != null && titlePlace == null) isolated(title!),
      if (filter.dateFilterBand case final band?) isolated(dayBandLabel(band)),
      for (final state in InstanceSyncStatus.displayOrder)
        if (filter.syncStates.contains(state))
          isolated(recordStateWord(state)),
    ].join(' · ');
    void clearSelection() => ref
        .read(tableControllerProvider(
          formId: formId,
          assignmentId: assignmentId,
        ).notifier)
        .clearSelection();
    Future<void> deleteSelected() async {
      final controller = ref.read(tableControllerProvider(
        formId: formId,
        assignmentId: assignmentId,
      ).notifier);
      final canDelete = await controller.canDeleteSelectedItems();
      if (!context.mounted) return;
      if (!canDelete) {
        _showProtectedDeletionMessage(context);
        return;
      }

      appLocator<ConfirmationService>().confirmAndExecute(
          context: context,
          title: S.of(context).confirm,
          body: S.of(context).confirmDeleteItemsSelected(ref
              .read(tableControllerProvider(
                formId: formId,
                assignmentId: assignmentId,
              ))
              .length),
          confirmLabel: S.of(context).delete,
          action: () async {
            final result = await controller.deleteSelectedItems();
            if (context.mounted &&
                result ==
                    LocalSubmissionDeletionResult.blockedByServerRetention) {
              _showProtectedDeletionMessage(context);
            }
          });
    }

    Future<void> sendSelected() async {
      final send = await ref
          .read(tableControllerProvider(
            formId: formId,
            assignmentId: assignmentId,
          ).notifier)
          .syncSelectedFinalizedItems();
      if (send == null) return;
      // Drafts are never sent: say how many were left, and why.
      if (send.draftsNotSent > 0 && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(S.of(context).draftsNotSent(send.draftsNotSent)),
        ));
      }
      await send.upload;
    }

    // Selected records that are ready to send (final, not sent yet).
    final ready = ref
            .watch(selectedFinalizedItemProvider(
              formId: formId,
              assignmentId: assignmentId,
            ))
            .value ??
        const ISet<String>.empty();
    // The record actions, labelled, in the table's selection header while
    // records are selected: send, move (the whole record or some of its
    // rows, one «نقل»), delete, and cancel the selection. An action that
    // cannot act on the selection stays, drawn unavailable, and a tap says
    // why: move acts on one record (the server's moveSplit off hides it);
    // send only on records ready to send, and says how many selected
    // drafts were not sent. Unavailable reads muted, not faded: the
    // scheme's outline grey, as dark or light as 4.5:1 on the header needs
    // and no more, plainly lighter than the actions that act; the disabled
    // 38 % read about 2:1 and its reason went unread.
    List<Widget>? recordActions(BuildContext context) {
      if (selected.isEmpty) return null;
      final s = S.of(context);
      final unavailable = TextButton.styleFrom(
          foregroundColor: legibleOn(
              cs.outline, Theme.of(context).secondaryHeaderColor,
              ratio: 4.6));
      final one = selected.length == 1;
      Widget placeAction(Key key, IconData icon, String label, String tooltip,
              Future<bool> Function() change) =>
          Tooltip(
            message: one ? tooltip : s.placementOneRecord,
            child: TextButton.icon(
              key: key,
              style: one ? null : unavailable,
              onPressed: () async {
                if (!one) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.placementOneRecord)));
                  return;
                }
                if (await change()) clearSelection();
              },
              icon: Icon(icon),
              label: Text(label),
            ),
          );
      return [
        TextButton.icon(
          key: const ValueKey('records-send'),
          style: ready.isEmpty ? unavailable : null,
          onPressed: sendSelected,
          icon: const Icon(Icons.cloud_upload_outlined),
          label: Text(s.send),
        ),
        if (appSettings.moveSplit)
          placeAction(
            const ValueKey('record-move'),
            Icons.edit_location_alt_outlined,
            s.recordMoveAction,
            s.recordMove,
            () => moveRecordToAnotherPlace(context,
                database: appLocator<AppDatabase>(), recordId: selected.single),
          ),
        TextButton.icon(
          key: const ValueKey('records-delete'),
          style: TextButton.styleFrom(foregroundColor: cs.error),
          onPressed: deleteSelected,
          icon: const Icon(Icons.delete_outline),
          label: Text(s.delete),
        ),
        TextButton.icon(
          key: const ValueKey('records-cancel-selection'),
          onPressed: clearSelection,
          icon: const Icon(Icons.close),
          label: Text(s.cancel),
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).records),
        // The filters open from the footer's one filter button; the bar
        // implies no drawer icon, whose meaning would change with the
        // selection.
        automaticallyImplyActions: false,
        // As on the summary: «مشاركة» and the ⓘ's note, labelled, in the
        // bar's menu; the server's `share` setting off hides «مشاركة», and
        // the ⓘ shows on the bar.
        actions: [
          if (appSettings.share)
            PopupMenuButton<VoidCallback>(
              key: const ValueKey('records-more'),
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              onSelected: (action) => action(),
              // The lines act in the screen's context: the menu's is gone
              // once a line is chosen.
              itemBuilder: (_) => [
                shareMenuItem(context,
                    key: const ValueKey('records-share'),
                    onShare: () => _shareRecords(context, ref,
                        formId: formId,
                        assignmentId: assignmentId,
                        recordIds: recordIds,
                        title: title,
                        now: now)),
                thisPhoneOnlyMenuItem(context,
                    key: const ValueKey('records-this-phone')),
              ],
            )
          else
            const ThisPhoneOnlyButton(key: ValueKey('records-this-phone')),
        ],
      ),
      endDrawer: FilterDrawer(
        formId: formId,
        assignmentId: assignmentId,
        recordIds: recordIds,
      ),
      body: Column(
        children: [
          Consumer(
            builder: (context, ref, child) {
              final formAsync = ref.watch(formTemplateProvider(formId: formId));
              return AsyncValueWidget(
                value: formAsync,
                valueBuilder: (templateModel) {
                  final formLabel = getItemLocalString(templateModel.label,
                      defaultString: templateModel.name);
                  return Expanded(
                    child: PaginatedItemsTable(
                      disabledCellColor: WidgetStateProperty.all(
                          darken(cs.surfaceContainerHighest, 0.1)),
                      templateModel: templateModel,
                      assignmentId: assignmentId,
                      recordIds: recordIds,
                      showOrgUnit: showOrgUnit,
                      onPlaces: (shown) => places.value = shown,
                      actions: recordActions(context),
                      header: _TableHeading(
                        name: formLabel,
                        about: about,
                        place: place,
                        // The badges count the form's records in the
                        // place; given records are counted where they
                        // were chosen.
                        badges: recordIds == null
                            ? SyncStatusBadgesView(
                                formId: formId, assignmentId: assignmentId)
                            : null,
                      ),
                    ),
                  );
                },
              );
            },
          ),
          SizedBox(
            height: 24,
          ),
        ],
      ),
      // A new record, while none is selected; the selected records' actions
      // are labelled in the table's header.
      floatingActionButton: selected.isNotEmpty
          ? null
          : FloatingActionButton(
              key: const ValueKey('add'),
              heroTag: 'records-add',
              tooltip: S.of(context).newRecord,
              onPressed: recordIds != null
                  ? (onAdd == null
                      ? null
                      : () {
                          // A record added from here shows with the given
                          // ones.
                          ref
                              .read(dataInstanceFilterProvider(
                                formId: formId,
                                assignmentId: assignmentId,
                                recordIds: recordIds,
                              ).notifier)
                              .showAddedSince(DateTime.now().toUtc());
                          onAdd!(context);
                        })
                  : canAdd == true
                      ? () => OneAtATime.newRecord.run(
                          context,
                          () async => appLocator<NavigationService>()
                              .navigateToFormFlowBootstrapper(
                                  formId: formId, assignmentId: assignmentId))
                      : null,
              child: const Icon(Icons.add),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startDocked,
      persistentFooterButtons: [
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: FilterBar(
              formId: formId,
              assignmentId: assignmentId,
              recordIds: recordIds,
            )),
      ],
      persistentFooterAlignment: AlignmentDirectional.centerEnd,
    );
  }
}

/// The table's heading: the form's name over what the records shown are
/// ([about]: their place, or «كل الأماكن», the day, the states), each line
/// cut at its end and both whole on long-press ([ScreenTitle]); then the
/// records' state badges beside them, or under them at a text size above
/// 1.3, so neither is squeezed.
class _TableHeading extends StatelessWidget {
  const _TableHeading(
      {required this.name, required this.about, this.place, this.badges});

  final String name;
  final String about;

  /// The place [about] starts with, when it names one: drawn as a place
  /// shows.
  final ({String name, String? code})? place;
  final Widget? badges;

  @override
  Widget build(BuildContext context) {
    final badges = this.badges;
    final title = ScreenTitle(
      key: const ValueKey('records-title'),
      title: name,
      subtitle: about,
      subtitlePlace: place,
      tooltip: [
        '${S.of(context).records} · $name',
        if (about.isNotEmpty) about,
      ].join('\n'),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          if (badges != null) badges,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: title),
        if (badges != null) badges,
      ],
    );
  }
}

/// The org unit [id] as a line of text names it: its name, then its code;
/// its id when it is not on the phone.
Future<({String name, String? code})?> _placeShown(
    AppDatabase db, String id) async {
  final place = await (db.select(db.orgUnits)..where((o) => o.id.equals(id)))
      .getSingleOrNull();
  return (name: placeNameOf(name: place?.name, id: id), code: place?.code);
}

/// Shares the records the table keeps, in the format the person picks
/// ([shareRecords]).
Future<void> _shareRecords(
  BuildContext context,
  WidgetRef ref, {
  required String formId,
  String? assignmentId,
  ISet<String>? recordIds,
  String? title,
  DateTime Function()? now,
}) =>
    shareRecords(
        context,
        () => _exportRecords(context, ref,
            formId: formId,
            assignmentId: assignmentId,
            recordIds: recordIds,
            title: title,
            now: now));

/// The records the table keeps, every page, one line each
/// ([RecordExport]): the record's id, its place, the day it was made on
/// the phone, its state and when the phone last tried to send it, the
/// evidence a dispute needs (the server's record settles it, found by the
/// id). The short text gives their number by state. Null once the screen
/// is gone.
Future<RecordExport?> _exportRecords(
  BuildContext context,
  WidgetRef ref, {
  required String formId,
  String? assignmentId,
  ISet<String>? recordIds,
  String? title,
  DateTime Function()? now,
}) async {
  final s = S.of(context);
  final localizations = MaterialLocalizations.of(context);
  final db = appLocator<AppDatabase>();
  final filter = ref.read(dataInstanceFilterProvider(
    formId: formId,
    assignmentId: assignmentId,
    recordIds: recordIds,
  ));
  final form = await ref.read(formTemplateProvider(formId: formId).future);
  final records =
      await db.dataInstancesDao.selectable(filter, paged: false).get();
  final scope = await readExportScope(db, {
    if (assignmentId != null) assignmentId,
    for (final record in records)
      if (record.assignment case final assignment?) assignment,
  });
  final formLabel = getItemLocalString(form.label, defaultString: form.name);
  final day = DateFormat('yyyy-MM-dd', 'en_US');
  final states = {
    for (final state in InstanceSyncStatus.displayOrder)
      state: records.where((record) => record.syncStatus == state).length,
  };
  // The header's filters line, read as a sentence: each label and each
  // value isolated, as the summary's is.
  final filters = [
    if (title != null) isolated(title),
    if (filter.syncStates.isNotEmpty)
      '${isolated(s.status)}: ${[
        for (final state in InstanceSyncStatus.displayOrder)
          if (filter.syncStates.contains(state))
            isolated(recordStateWord(state)),
      ].join(' · ')}',
    if (filter.dateFilterBand case final band?)
      '${isolated(s.entryDay)}: ${isolated(dayBandLabel(band))}',
    if (filter.searchTerm case final search? when search.isNotEmpty)
      '${isolated(localizations.searchFieldLabel)}: ${isolated(search)}',
  ];
  final at = (now ?? DateTime.now)();
  final activity = scope.activities.join(s.listSeparator);
  if (!context.mounted) return null;
  return RecordExport(
    name: exportName(formLabel, at),
    header: exportHeader(
      form: formLabel,
      activity: activity,
      teams: scope.teams,
      at: at,
      filters: filters.isEmpty ? s.all : filters.join(' · '),
    ),
    headings: [
      s.recordId,
      s.place,
      s.entryDay,
      s.status,
      s.lastSendAttempt,
    ],
    // Every cell text: an id, a place, a day, a state, a time.
    rows: [
      for (final record in records)
        [
          record.id,
          record.orgUnitLabel ?? '',
          if (record.createdDate case final made?)
            day.format(made.toLocal())
          else
            '',
          recordStateWord(record.syncStatus),
          if (record.lastSendAttempt case final attempt?)
            exportTime(attempt)
          else
            '',
        ],
    ],
    rightToLeft: Directionality.of(context) == TextDirection.rtl,
    text: exportText(
      form: formLabel,
      activity: activity,
      at: at,
      totals: [
        '${s.records}: ${records.length}',
        [
          for (final MapEntry(key: state, value: count) in states.entries)
            if (count > 0) '${recordStateWord(state)} $count',
        ].join(' · '),
      ].where((line) => line.isNotEmpty).toList(),
    ),
  );
}

void _showProtectedDeletionMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(S.of(context).serverRetainedSubmissionsCannotBeDeleted),
    ),
  );
}
