import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/core/common/confirmation_service.dart';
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
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:stacked_services/stacked_services.dart';

class TableScreen extends HookConsumerWidget {
  const TableScreen({
    super.key,
    required this.formId,
    this.assignmentId,
    this.recordIds,
    this.title,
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

  /// A column names each record's place: the records span places.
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
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).userSavedInstances),
        actions: [
          // A record not yet received by the server can change place.
          if (selected.length == 1)
            PopupMenuButton<void Function()>(
              key: const ValueKey('record-actions'),
              tooltip: S.of(context).recordActions,
              onSelected: (action) {
                dial.value = false;
                action();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('record-move'),
                  value: () async {
                    final moved = await moveRecordToAnotherPlace(
                      context,
                      database: appLocator<AppDatabase>(),
                      recordId: selected.single,
                    );
                    if (moved) {
                      ref
                          .read(tableControllerProvider(
                            formId: formId,
                            assignmentId: assignmentId,
                          ).notifier)
                          .clearSelection();
                    }
                  },
                  child: ListTile(
                    leading: const Icon(Icons.edit_location_alt_outlined),
                    title: Text(S.of(context).recordMove),
                  ),
                ),
                PopupMenuItem(
                  key: const ValueKey('record-split'),
                  value: () async {
                    final split = await splitRecordToAnotherPlace(
                      context,
                      database: appLocator<AppDatabase>(),
                      recordId: selected.single,
                    );
                    if (split) {
                      ref
                          .read(tableControllerProvider(
                            formId: formId,
                            assignmentId: assignmentId,
                          ).notifier)
                          .clearSelection();
                    }
                  },
                  child: ListTile(
                    leading: const Icon(Icons.call_split),
                    title: Text(S.of(context).recordSplit),
                  ),
                ),
              ],
            ),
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
                      header: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title == null
                                  ? formLabel
                                  : '$formLabel · $title',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // The badges count the form's records in the
                          // place; given records are counted where they
                          // were chosen.
                          if (recordIds == null)
                            SyncStatusBadgesView(
                                formId: formId, assignmentId: assignmentId),
                        ],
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
                ? () {
                    appLocator<NavigationService>()
                        .navigateToFormFlowBootstrapper(
                            formId: formId, assignmentId: assignmentId);
                  }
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

void _showProtectedDeletionMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(S.of(context).serverRetainedSubmissionsCannotBeDeleted),
    ),
  );
}
