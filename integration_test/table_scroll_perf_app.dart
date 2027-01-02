import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_submission_screen.widget.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:reactive_forms/reactive_forms.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/app_theme.dart';
import '../test/support/placement_forms.dart';
import '../test/support/records_harness.dart';
import '../test/support/summary_forms.dart';

/// The records table or a repeat's table on a phone, in profile mode, on
/// invented data, to measure their scroll as the summary's was measured:
/// fixed `adb shell input swipe` gestures over the table, and the UI
/// thread's frames from the VM timeline, semantics included.
///
/// An app, not a test: the ordinary binding takes the phone's own touches,
/// and an accessibility service on the phone turns semantics on as it does
/// in the app. The database is in memory and the preferences are mocked: it
/// reads and writes nothing of the app's own on the phone.
///
/// Which table, `--dart-define=PERF_TABLE=`:
/// - `records` (the default): the records table of a household form, 120
///   records of one place, 10 a page; its pager offers up to 60.
/// - `repeat`: a form screen on a record of 300 members, eight values each,
///   5 a page; its pager offers up to 50. The swipes scroll the form with
///   the table in it.
///
/// Only with an APK whose id is checked first, as for the summary's
/// measurement (`integration_test/summary_scroll_perf_test.dart`):
///
/// ```sh
/// flutter build apk --profile \
///   -t integration_test/table_scroll_perf_app.dart \
///   --dart-define=PERF_TABLE=records
/// aapt dump badging build/app/outputs/flutter-apk/app-profile.apk \
///   | grep "package: name='org.datarun.app.perf'"
/// ```
///
/// Every form, place and value here is invented.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appLocator.reset();
  SharedPreferences.setMockInitialValues({});
  final db = AppDatabase(executor: NativeDatabase.memory(), userId: 'perf');
  await registerRecordsServices(db);
  const table = String.fromEnvironment('PERF_TABLE', defaultValue: 'records');
  final home = table == 'repeat' ? await _repeat(db) : await _records(db);
  runApp(ProviderScope(
    overrides: home.overrides,
    child: MaterialApp(
      locale: const Locale('en'),
      theme: appTheme(),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: home.screen,
    ),
  ));
}

typedef _Home = ({Widget screen, List<Override> overrides});

/// 120 records of the household form in one place, each of two households.
Future<_Home> _records(AppDatabase db) async {
  await storeTestTeam(db, 'team-own', code: '7');
  await storeTestOptionSet(db, 'workDays', {'d1': 'Day one', 'd2': 'Day two'});
  await storeTestAssignment(db,
      assignment: 'a-1',
      orgUnit: 'ou-1',
      orgUnitName: 'Village one',
      orgUnitCode: '1001',
      team: 'team-own');
  final form = await storeHouseholdForm(db);
  await grantTestForm(db, householdForm, ['a-1']);
  for (var r = 1; r <= 120; r++) {
    await storeTestRecord(db,
        id: 'r$r',
        formId: householdForm,
        assignment: 'a-1',
        state: r.isEven ? InstanceSyncStatus.synced : InstanceSyncStatus.draft,
        createdDate: DateTime.utc(2026, 12, 1 + r % 20, 9),
        data: householdRecord(
            workDay: r.isEven ? 'd1' : 'd2',
            status: 'DONE',
            households: [
              for (var h = 1; h <= 2; h++)
                household(
                    population: r + h,
                    nets: 1 + h,
                    weight: 0.25 * h,
                    headAge: '1980-01-0$h',
                    hasNet: h.isEven,
                    headName: 'Head $r-$h'),
            ]));
  }
  return (
    screen: TableScreen(formId: form.id, assignmentId: 'a-1'),
    overrides: [
      formTemplateProvider(formId: form.id).overrideWith((ref) async => form),
    ],
  );
}

/// A record of 300 members, eight values each, on its form screen.
Future<_Home> _repeat(AppDatabase db) async {
  const members = 300;
  const values = 8;
  const formId = 'form-members';
  const recordId = 'rec00000001';
  appLocator.registerSingleton<HintProvider>(const HintProviderImpl());
  final stored = {
    'main': {
      'members': [
        for (var i = 1; i <= members; i++)
          {
            '_id': 'mem$i',
            'age': 20 + i % 60,
            for (var v = 1; v <= values; v++) 'note$v': 'Note $v of $i',
          },
      ],
    },
  };
  final form = await storeTestForm(db, formId, label: 'Visit', sections: [
    testSection('main', label: 'The visit'),
    testSection('main.members', repeatable: true, order: 2, label: 'Members'),
  ], fields: [
    testField('day01', 'day', 'Text', 'main', 'Day'),
    testField('age01', 'age', 'Integer', 'main.members', 'Age'),
    for (var v = 1; v <= values; v++)
      testField('not0$v', 'note$v', 'Text', 'main.members', 'Note $v'),
  ]);
  await storeTestAssignment(db,
      assignment: 'a-1',
      orgUnit: 'ou-1',
      orgUnitName: 'Village one',
      orgUnitCode: '1001');
  await storeTestPlace(db, 'ou-1', name: 'Village one', code: '1001');
  await grantTestForm(db, formId, ['a-1']);
  await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
        id: recordId,
        formTemplate: formId,
        templateVersion: testVersionId(formId, 1),
        assignment: const Value('a-1'),
        syncState: InstanceSyncStatus.draft,
        isToUpdate: false,
        formData: Value(stored),
      ));
  final repository = FormTemplateRepository.inMemory(formTemplateModel: form);
  final group =
      FormGroup(FormElementControlBuilder.formDataControls(repository, stored));
  final root = Section(
    template: repository.rootSection,
    form: group,
    elements: FormElementBuilder.buildFormElements(group, repository,
        initialFormValue: stored),
  )
    ..bindControlReferences()
    ..resolveDependencies()
    ..evaluate(emitEvent: false);
  final instance = FormInstance(
    submissionId: recordId,
    entryStarted: DateTime(2026),
    enabled: true,
    form: group,
    rootSection: root,
    formFlatTemplate: repository,
    formMetadata: FormMetadata(
        formId: formId,
        versionUid: testVersionId(formId, 1),
        submission: recordId,
        assignmentId: 'a-1'),
    fieldKeysRegistery: FieldContextRegistry(),
  );
  await openFormScope(recordId, (getIt) async {
    getIt
      ..registerSingleton<FormTemplateRepository>(repository)
      ..registerSingleton<FormInstance>(instance)
      ..registerSingleton<FieldContextRegistry>(instance.fieldKeysRegistery);
  });
  return (
    screen: FormSubmissionScreen(
      submissionId: recordId,
      formId: formId,
      versionId: testVersionId(formId, 1),
      assignmentId: 'a-1',
    ),
    overrides: <Override>[],
  );
}
