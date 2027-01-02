import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_summary/application/summary_reader.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Opens the summary of one of the activity's forms: the only form that has
/// records on this phone, or the one the person picks from the activity's
/// forms, each shown with its number of records.
Future<void> openFormSummary(BuildContext context, String activityId) async {
  final forms = await readActivityForms(appLocator<AppDatabase>(),
      activityId: activityId);
  if (!context.mounted) return;
  final withRecords = forms.where((form) => form.records > 0).toList();
  final formId = withRecords.length == 1
      ? withRecords.single.formId
      : await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          builder: (context) => _FormChooser(forms: forms),
        );
  if (formId == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => FormSummaryScreen(activityId: activityId, formId: formId),
  ));
}

class _FormChooser extends StatelessWidget {
  const _FormChooser({required this.forms});

  final List<SummaryFormChoice> forms;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(s.chooseForm,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            if (forms.isEmpty) ListTile(title: Text(s.summaryNoRecords)),
            for (final form in forms)
              ListTile(
                leading: const Icon(Icons.summarize_outlined),
                title: Text(form.label),
                trailing: Text('${form.records}',
                    textDirection: TextDirection.ltr),
                onTap: () => Navigator.of(context).pop(form.formId),
              ),
          ],
        ),
      ),
    );
  }
}
