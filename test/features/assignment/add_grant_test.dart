import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/data/form_template_list_service.dart';
import 'package:datarunmobile/data/option_set_service.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/form_display.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:datarunmobile/features/data_instance/presentation/table_screen.dart';
import 'package:datarunmobile/features/form/application/form_provider.dart';
import 'package:datarunmobile/features/form/presentation/form_submission_create.widget.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

import '../../support/records_harness.dart';

/// A form is offered to add a record only where its grant lets the person
/// make one: the add or the edit permission, the rule the server applies to
/// a new record (AssignmentFormAccessService.canSubmitData). A view-only
/// grant shows its form's records and offers no add (N6).
///
/// Every form, village and team here is invented.
void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    await registerRecordsServices(db);
    appLocator.registerSingleton<FormTemplateListService>(
        FormTemplateListService(optionSetService: OptionSetService()));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  Future<void> grant(String assignment, String form,
          {bool add = false, bool edit = false}) =>
      db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
            assignment: assignment,
            form: form,
            canAddSubmissions: Value(add),
            canEditSubmissions: Value(edit),
          ));

  /// North granted three stored forms: one to add, one to edit, one to
  /// view; South granted the one to view only.
  Future<Map<String, FormTemplateModel>> store() async {
    final forms = <String, FormTemplateModel>{};
    await storeTestTeam(db, 'team-1', code: '1');
    await storeTestAssignment(db,
        assignment: 'a-north',
        orgUnit: 'ou-north',
        orgUnitName: 'North',
        orgUnitCode: '0412');
    await storeTestAssignment(db,
        assignment: 'a-south',
        orgUnit: 'ou-south',
        orgUnitName: 'South',
        orgUnitCode: '0413');
    for (final form in ['form-add', 'form-edit', 'form-view']) {
      forms[form] = await storeTestForm(db, form,
          label: 'Label of $form',
          sections: [testSection('main')],
          fields: [testField('txt01', 'note', 'Text', 'main', 'Note')]);
    }
    await grant('a-north', 'form-add', add: true);
    await grant('a-north', 'form-edit', edit: true);
    await grant('a-north', 'form-view');
    await grant('a-south', 'form-view');
    return forms;
  }

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  test('the list counts the stored forms each assignment can add a record of',
      () async {
    await store();
    final listed =
        await db.assignmentsDao.allAssignments(activityId: testActivity);
    expect({
      for (final a in listed)
        a.id: (a.formCount, a.availableFormCount, a.addableFormCount),
    }, {
      'a-north': (3, 3, 2),
      'a-south': (1, 1, 0),
    });
  });

  test('add from a summary offers only the assignments whose grant can add',
      () async {
    await store();
    for (final (form, assignments) in [
      ('form-add', ['a-north']),
      ('form-edit', ['a-north']),
      ('form-view', <String>[]),
    ]) {
      final targets = await readAddTargets(db,
          activityId: testActivity, formId: form);
      expect(targets.map((t) => t.assignment), assignments, reason: form);
    }
  });

  testWidgets('the form sheet lists the forms the grant can add, not the '
      'view-only one', (tester) async {
    await tester.runAsync(store);
    await pumpRecordsScreen(
      tester,
      Scaffold(
        body: FormSubmissionCreate(assignmentId: 'a-north', onTap: (_) {}),
      ),
      settle: false,
    );
    await frames(tester);
    expect(find.textContaining('Label of form-add'), findsOneWidget);
    expect(find.textContaining('Label of form-edit'), findsOneWidget);
    expect(find.textContaining('Label of form-view'), findsNothing);
    expect(tester.takeException(), isNull);
    await unmountRecordsScreen(tester);
  });

  for (final (assignment, canAdd) in [('a-north', true), ('a-south', false)]) {
    testWidgets(
        'the detail page of ${canAdd ? 'an assignment that can add' : 'a '
            'view-only assignment'} lists its forms for their records, and '
        '${canAdd ? 'offers' : 'does not offer'} add', (tester) async {
      await tester.runAsync(store);
      await pumpRecordsScreen(
        tester,
        AssignmentDetailPage(
          assignment: AssignmentModel(
            id: assignment,
            orgUnit: IdentifiableModel(id: 'ou', code: '04', name: 'Village'),
            team: IdentifiableModel(id: 'team-1', code: '1', name: '1'),
          ),
        ),
        settle: false,
      );
      await frames(tester);
      expect(find.byType(FormDisplay), findsNWidgets(canAdd ? 3 : 1));
      final add = tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton));
      expect(add.onPressed != null, canAdd);
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });

    testWidgets(
        'the list\'s form button ${canAdd ? 'opens' : 'is off for'} '
        '${canAdd ? 'an assignment that can add' : 'a view-only one'}, in '
        'cards and in the table', (tester) async {
      final model = AssignmentModel(
        id: assignment,
        orgUnit: IdentifiableModel(id: 'ou', code: '04', name: 'Village'),
        team: IdentifiableModel(id: 'team-1', code: '1', name: '1'),
        formCount: canAdd ? 3 : 1,
        availableFormCount: canAdd ? 3 : 1,
        addableFormCount: canAdd ? 2 : 0,
      );
      for (final cards in [true, false]) {
        await pumpRecordsScreen(
          tester,
          const AssignmentScreen(activityId: testActivity),
          screen: const Size(1280, 800),
          overrides: [
            filterAssignmentsProvider(testActivity)
                .overrideWith((ref) async => [model]),
            filterQueryProvider
                .overrideWithValue(AssignmentFilterQuery(isCardView: cards)),
          ],
          settle: false,
        );
        await frames(tester);
        // The row's button; the table's heading shows the same sign.
        final button = tester.widget<IconButton>(find
            .ancestor(
                of: find.byIcon(Icons.document_scanner),
                matching: find.byType(IconButton))
            .first);
        expect(button.onPressed != null, canAdd,
            reason: cards ? 'cards' : 'table');
        expect(tester.takeException(), isNull);
        await unmountRecordsScreen(tester);
      }
    });
  }

  for (final (form, canAdd) in [('form-add', true), ('form-view', false)]) {
    testWidgets(
        'the records table of ${canAdd ? 'a form the grant can add' : 'a '
            'view-only form'} on an assignment ${canAdd ? 'offers' : 'does '
            'not offer'} add', (tester) async {
      final model = (await tester.runAsync(store))![form]!;
      final navigation = _RecordingNavigation();
      appLocator.registerSingleton<NavigationService>(navigation);
      await pumpRecordsScreen(
        tester,
        TableScreen(formId: form, assignmentId: 'a-north'),
        locale: const Locale('ar'),
        screen: const Size(360, 640),
        overrides: [
          formTemplateProvider(formId: form).overrideWith((ref) async => model),
        ],
        settle: false,
      );
      await frames(tester);
      final add = find.byKey(const ValueKey('add'));
      expect(add, findsOneWidget);
      expect(tester.widget<FloatingActionButton>(add).onPressed != null,
          canAdd);
      if (canAdd) {
        await tester.tap(add);
        await tester.pump();
        expect(navigation.opened, [(form, 'a-north')]);
      }
      expect(tester.takeException(), isNull);
      await unmountRecordsScreen(tester);
    });
  }
}

/// Records the forms the screens open instead of opening them.
class _RecordingNavigation extends NavigationService {
  final opened = <(String?, String?)>[];

  @override
  Future<T?>? navigateTo<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    if (routeName == Routes.formFlowBootstrapper &&
        arguments is FormFlowBootstrapperArguments) {
      opened.add((arguments.formId, arguments.assignmentId));
    }
    return Future<T?>.value();
  }
}
