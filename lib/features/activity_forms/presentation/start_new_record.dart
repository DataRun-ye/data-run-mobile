import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/commons/custom_widgets/assignment_picker.dart';
import 'package:datarunmobile/core/util/one_at_a_time.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

/// A form's "+": a new record of [formId] in [activityId], where the add
/// rule offers it ([readNewRecordTargets]). With one place (one
/// assignment), the form opens at once and the place question applies as
/// on every start. With several, the place picker, titled «اختر المكان»
/// over [formLabel], lists them (code, name, nearest parent; the team
/// where a place repeats), the places worked today first, each tagged
/// «اليوم»; a pick names the place, so the form opens without asking
/// again.
///
/// One start at a time ([OneAtATime.newRecord]): a double tap opens one
/// picker, never a second left behind the first.
Future<void> startNewRecord(
  BuildContext context, {
  required String activityId,
  required String formId,
  required String formLabel,
}) =>
    OneAtATime.newRecord.run(
        context,
        () => _startNewRecord(context,
            activityId: activityId, formId: formId, formLabel: formLabel));

Future<void> _startNewRecord(
  BuildContext context, {
  required String activityId,
  required String formId,
  required String formLabel,
}) async {
  final (:targets, :today) = await readNewRecordTargets(
      appLocator<AppDatabase>(),
      activityId: activityId,
      formId: formId);
  if (!context.mounted) return;
  if (targets.isEmpty) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(S.of(context).newRecordNowhere)));
    return;
  }
  final atOnce = targets.length == 1;
  final assignment = atOnce
      ? targets.single.assignment
      : await pickAssignment(context, targets,
          title: S.of(context).choosePlace, subtitle: formLabel, today: today);
  if (assignment == null) return;
  appLocator<NavigationService>().navigateToFormFlowBootstrapper(
    formId: formId,
    assignmentId: assignment,
    placePicked: !atOnce,
    parameters: {'formId': formId, 'assignmentId': assignment},
  );
}
