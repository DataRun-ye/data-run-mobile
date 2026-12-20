import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/highlighted_by_value_label.dart';
import 'package:datarunmobile/commons/custom_widgets/highlighted_label_with_icon.dart';
import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/data/assignment_form_grants.dart';
import 'package:datarunmobile/data/teams.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/form_display.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/form_prefix_version_badge.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/team_display.dart';
import 'package:datarunmobile/features/form/presentation/form_submission_create.widget.dart';
import 'package:datarunmobile/features/sync_badges/sync_status_badges_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stacked_services/stacked_services.dart';

class AssignmentDetailPage extends ConsumerWidget {
  AssignmentDetailPage({super.key, required this.assignment});

  final AssignmentModel assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    // The assignment's own forms, read for it alone: the list does not carry
    // every assignment's forms.
    final userForms =
        ref.watch(userAvailableFormsProvider(assignment: assignment.id)).value ??
            const <AssignmentFormAvailability>[];
    final availableForms =
        userForms.where((form) => form.isAvailableLocally).toList();

    return Scaffold(
      appBar: AppBar(
        title: Wrap(
          spacing: 3,
          children: [
            Text(S.of(context).assignmentDetail),
            VerticalDivider(color: cs.onPrimary),
            TeamDisplay(team: assignment.team, row: true),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildEntityInfo(assignment, '', context),
              const SizedBox(height: 32.0),
              HighlightedLabelWithIcon(
                  Icons.document_scanner,
                  availableForms.length == userForms.length
                      ? '(${S.of(context).form(availableForms.length)})'
                      : '(${availableForms.length}/${S.of(context).form(userForms.length)})',
                  ''),
              // Form Submissions Section
              const SizedBox(height: 20.0),
              Divider(),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ListView.separated(
                    shrinkWrap: true,
                    separatorBuilder: (_, __) => const Divider(
                      height: 0,
                      thickness: 0.2,
                      indent: 16,
                      endIndent: 16,
                    ),
                    itemCount: availableForms.length,
                    itemBuilder: (BuildContext context, int index) {
                      final form = availableForms[index].assignmentForm;

                      return ListTile(
                        leading: FormPrefixVersionBadge(form: form.form),
                        title: FormDisplay(
                          form: form.form,
                          prefix: '${index + 1}. ',
                        ),
                        subtitle: SyncStatusBadgesView(
                            formId: form.form, assignmentId: form.assignment),
                        trailing: const Icon(Icons.chevron_right),
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 6.0, horizontal: 6.0),
                        onTap: () {
                          appLocator<NavigationService>().navigateToTableScreen(
                              formId: form.form, assignmentId: form.assignment);
                        },
                      );

                      // return TableExpansible(form: form);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      // Every stored form is listed for its records; add only where the
      // grant lets the person make one.
      floatingActionButton: FloatingActionButton(
        onPressed: availableForms
                .any((form) => grantAllowsAdding(form.assignmentForm))
            ? () async {
                await showFormSelectionBottomSheet(context, assignment.id);
              }
            : null,
        child: const Icon(Icons.document_scanner),
        tooltip: S.of(context).openNewForm,
      ),
    );
  }

  Widget _buildEntityInfo(
      AssignmentModel assignment, String searchQuery, BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.location_on),
        const SizedBox(width: 4),
        HighlightedByValueLabel(
            '${assignment.orgUnit.code ?? ''}-${assignment.orgUnit.name}',
            searchQuery,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
      ],
    );
  }
}

Future<void> showFormSelectionBottomSheet(
    BuildContext context, String assignmentId) async {
  try {
    await showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return FormSubmissionCreate(
          assignmentId: assignmentId,
          onTap: (templateId) async {
            Navigator.of(context).pop();
            appLocator<NavigationService>().navigateToFormFlowBootstrapper(
              formId: templateId,
              assignmentId: assignmentId,
              parameters: {
                'formId': templateId,
                'assignmentId': assignmentId,
              },
            );
            // goToDataEntryForm(context, assignment, createdSubmission);
          },
        );
      },
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${S.of(context).errorOpeningForm}: ${ErrorMessage.getMessage(e)}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
    return;
  }
}
