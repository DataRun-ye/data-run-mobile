import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/core/common/confirmation_service.dart';
import 'package:datarunmobile/commons/custom_widgets/day_band_label.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/util/one_at_a_time.dart';
import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/common_ui_element/common/app_colors.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/table.providers.dart';
import 'package:datarunmobile/features/data_instance/application/table_controller.provider.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_widget.dart';
import 'package:datarunmobile/features/data_instance/presentation/widgets/action_fab.dart';
import 'package:datarunmobile/features/data_instance/presentation/widgets/filter_bar.dart';
import 'package:datarunmobile/features/data_instance/presentation/widgets/filter_drawer.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/status_icon.dart';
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
  });

  final String formId;
  final String? assignmentId;

  /// Only these records, when given: the records behind a summary row.
  final ISet<String>? recordIds;

  /// What the records have in common, named in the header after the form:
  /// the summary row's group.
  final String? title;

  /// The place [title] names, when it names one: the summary row of a
  /// place.
  final String? titlePlace;

  /// A column names each record's place until the table has read its
  /// records; then whenever they span places.
  final bool showOrgUnit;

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
    // The open dial lies in the app's overlay, above any screen pushed over
    // the table, where it would catch the taps meant for that screen: a
    // record action closes it first.
    final dial = useValueNotifier(true);
    // The places of the records shown, from the table's last load: a title
    // that names a place stays only while every record shown is in it.
    final places = useState<Set<String>?>(null);
    final shownPlaces = places.value;
    final titleHolds = titlePlace == null ||
        shownPlaces == null ||
        shownPlaces.every((place) => place == titlePlace);
    void clearSelection() => ref
        .read(tableControllerProvider(
          formId: formId,
          assignmentId: assignmentId,
        ).notifier)
        .clearSelection();
    // The record actions, labelled, in the table's selection header while
    // records are selected. They act on one record; with more they stay,
    // drawn unavailable, and a tap says why. The server's moveSplit off
    // hides them.
    List<Widget>? recordActions(BuildContext context) {
      if (selected.isEmpty || !appSettings.moveSplit) return null;
      final s = S.of(context);
      final one = selected.length == 1;
      Widget action(Key key, IconData icon, String label, String tooltip,
              Future<bool> Function() change) =>
          Tooltip(
            message: one ? tooltip : s.placementOneRecord,
            child: TextButton.icon(
              key: key,
              style: one
                  ? null
                  : TextButton.styleFrom(
                      foregroundColor: cs.onSurface.withValues(alpha: 0.38)),
              onPressed: () async {
                if (!one) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.placementOneRecord)));
                  return;
                }
                // The open dial lies in the app's overlay, above any screen
                // pushed over the table.
                dial.value = false;
                if (await change()) clearSelection();
              },
              icon: Icon(icon),
              label: Text(label),
            ),
          );
      // The header is one fixed row: the pair takes at most 60 % of it,
      // the count of the selected records the rest, and shrinks only when
      // its labels would not fit, never overflowing.
      return [
        ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                action(
                  const ValueKey('record-move'),
                  Icons.edit_location_alt_outlined,
                  s.recordMoveAction,
                  s.recordMove,
                  () => moveRecordToAnotherPlace(context,
                      database: appLocator<AppDatabase>(),
                      recordId: selected.single),
                ),
                action(
                  const ValueKey('record-split'),
                  Icons.call_split,
                  s.splitAction,
                  s.recordSplit,
                  () => splitRecordToAnotherPlace(context,
                      database: appLocator<AppDatabase>(),
                      recordId: selected.single),
                ),
              ],
            ),
          ),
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
                        title: title)),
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
                        name: title == null || !titleHolds
                            ? formLabel
                            : '$formLabel · $title',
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
      floatingActionButton: ActionFAB(
        formId: formId,
        assignmentId: assignmentId,
        openCloseDial: dial,
        onAddNew: recordIds != null
            ? (onAdd == null
                ? null
                : () {
                    // A record added from here shows with the given ones.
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
        onDelete: () async {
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
                        LocalSubmissionDeletionResult
                            .blockedByServerRetention) {
                  _showProtectedDeletionMessage(context);
                }
              });
        },
        onBulkSync: () async {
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
        },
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

/// The table's heading: the form's name, then its records' state badges
/// beside it; at a text size above 1.3 the badges go under the name,
/// which takes two lines, so neither is cut.
class _TableHeading extends StatelessWidget {
  const _TableHeading({required this.name, this.badges});

  final String name;
  final Widget? badges;

  @override
  Widget build(BuildContext context) {
    final badges = this.badges;
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (badges != null) badges,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
        if (badges != null) badges,
      ],
    );
  }
}

/// Shares the records the table keeps, every page, one line each ([RecordExport]):
/// the record's id, its place, the day it was made on the phone, its state
/// and when the phone last tried to send it, the evidence a dispute needs
/// (the server's record settles it, found by the id). The short text gives
/// their number by state. One share at a time ([OneAtATime.share]).
Future<void> _shareRecords(
  BuildContext context,
  WidgetRef ref, {
  required String formId,
  String? assignmentId,
  ISet<String>? recordIds,
  String? title,
}) =>
    OneAtATime.share.run(
        context,
        () => _shareTheRecords(context, ref,
            formId: formId,
            assignmentId: assignmentId,
            recordIds: recordIds,
            title: title));

Future<void> _shareTheRecords(
  BuildContext context,
  WidgetRef ref, {
  required String formId,
  String? assignmentId,
  ISet<String>? recordIds,
  String? title,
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
  final filters = [
    if (title != null) title,
    if (filter.syncStates.isNotEmpty)
      '${s.status}: ${[
        for (final state in InstanceSyncStatus.displayOrder)
          if (filter.syncStates.contains(state)) syncStateLabel(state),
      ].join(' · ')}',
    if (filter.dateFilterBand case final band?)
      '${s.entryDay}: ${dayBandLabel(band)}',
    if (filter.searchTerm case final search? when search.isNotEmpty)
      '${localizations.searchFieldLabel}: $search',
  ];
  final at = DateTime.now();
  final activity = scope.activities.join('، ');
  if (!context.mounted) return;
  await shareRecordExport(
      context,
      RecordExport(
        fileName: exportFileName(formLabel, at),
        csv: csvOf([
          ...exportHeader(
            form: formLabel,
            activity: activity,
            teams: scope.teams,
            at: at,
            filters: filters.isEmpty ? s.all : filters.join(' · '),
          ),
          [s.recordId, s.place, s.entryDay, s.status, s.lastSendAttempt],
          for (final record in records)
            [
              record.id,
              record.orgUnitLabel ?? '',
              if (record.createdDate case final made?)
                day.format(made.toLocal())
              else
                '',
              syncStateLabel(record.syncStatus),
              if (record.lastSendAttempt case final attempt?)
                exportTime(attempt)
              else
                '',
            ],
        ]),
        text: exportText(
          form: formLabel,
          activity: activity,
          at: at,
          totals: [
            '${s.records}: ${records.length}',
            [
              for (final MapEntry(key: state, value: count) in states.entries)
                if (count > 0) '${syncStateLabel(state)} $count',
            ].join(' · '),
          ].where((line) => line.isNotEmpty).toList(),
        ),
      ));
}

void _showProtectedDeletionMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(S.of(context).serverRetainedSubmissionsCannotBeDeleted),
    ),
  );
}
