import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/core/exception/d_exception.dart';
import 'package:datarunmobile/data/form_template_list_service.dart';
import 'package:datarunmobile/data/option_set_service.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/form_flow_bootstrapper_controller.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:datarunmobile/features/scanned_code/application/stored_code_validator.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show RouteTransitionsBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:stacked_services/stacked_services.dart';

import '../features/scanned_code/support/itn_labels.dart';
import '../support/records_harness.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'test-user',
    );
    appLocator.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  test('new submission bootstrap requires a form id', () async {
    final controller = FormFlowBootstrapperController();

    await expectLater(
      controller.bootstrapFlow(null),
      throwsA(isA<DException>()),
    );
  });

  test('failed form construction drops the submission scope', () async {
    await db.into(db.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: 'submission-1',
            formTemplate: 'form-1',
            templateVersion: 'missing-version',
            syncState: InstanceSyncStatus.draft,
            isToUpdate: false,
          ),
        );
    final controller = FormFlowBootstrapperController();

    await expectLater(
      controller.bootstrapFlow('submission-1'),
      throwsA(anything),
    );

    expect(appLocator.hasScope('submission-1'), isFalse);
  });

  test(
      'a form opens from what the phone stores of the form and the record '
      'alone: no user attributes, no device information', () async {
    await storeTestForm(db, 'form-1',
        sections: [testSection('main')],
        fields: [testField('nam01', 'name', 'Text', 'main', 'Name')]);
    await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: 'submission-1',
          formTemplate: 'form-1',
          templateVersion: testVersionId('form-1', 1),
          syncState: InstanceSyncStatus.draft,
          isToUpdate: false,
          formData: const Value({
            'main': {'name': 'Kept'},
          }),
        ));
    final navigation = _RecordingNavigation();
    appLocator
      ..registerSingleton<NavigationService>(navigation)
      ..registerSingleton<OptionSetService>(OptionSetService())
      ..registerSingleton<FormTemplateListService>(
          FormTemplateListService(optionSetService: OptionSetService()));

    await FormFlowBootstrapperController().bootstrapFlow('submission-1');

    expect(navigation.replacedWith, [Routes.formSubmissionScreen]);
    final instance = appLocator<FormInstance>();
    expect(instance.formSection.value['main'], {'name': 'Kept'});
    await closeFormScope('submission-1');
  });

  group('a record\'s scanned codes, as the form opens it', () {
    /// A raw scan an app up to 6.1.x stored, at the record's field and in
    /// a row, in a record of [state] the person may edit: its assignment
    /// grants the form. With [refusedWith], the record is sent first and
    /// the upload answers it refused with that text.
    Future<FormInstance> open(InstanceSyncStatus state,
        {required bool toUpdate, String? refusedWith}) async {
      await storeTestForm(db, 'form-1', sections: [
        testSection('main'),
        testSection('main.bales', repeatable: true),
      ], fields: [
        testField('pal01', 'pallet', 'ScannedCode', 'main', 'Pallet'),
        testField('cod01', 'code', 'ScannedCode', 'main.bales', 'Code'),
      ]);
      await storeTestAssignment(db, assignment: 'assignment-1', orgUnit: 'ou');
      await grantTestForm(db, 'form-1', ['assignment-1']);
      await db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
            id: 'submission-1',
            formTemplate: 'form-1',
            templateVersion: testVersionId('form-1', 1),
            assignment: const Value('assignment-1'),
            syncState: state,
            isToUpdate: toUpdate,
            formData: const Value({
              'main': {
                'pallet': baleNumberStrip,
                'bales': [
                  {'_id': 'row-0', 'code': baleNumberStrip},
                ],
              },
            }),
          ));
      if (refusedWith != null) {
        final dao = db.dataInstancesDao;
        await dao.applyUploadResult(
            await dao.prepareUpload(['submission-1']),
            ImportSummaryModel(
                created: const [],
                updated: const [],
                failed: {'submission-1': refusedWith}));
      }
      appLocator
        ..registerSingleton<NavigationService>(_RecordingNavigation())
        ..registerSingleton<OptionSetService>(OptionSetService())
        ..registerSingleton<FormTemplateListService>(
            FormTemplateListService(optionSetService: OptionSetService()));
      await FormFlowBootstrapperController().bootstrapFlow('submission-1');
      addTearDown(() => closeFormScope('submission-1'));
      return appLocator<FormInstance>();
    }

    FieldInstance<dynamic> pallet(FormInstance instance) =>
        (instance.formSection.element('main') as Section).element('pallet')
            as FieldInstance<dynamic>;
    RepeatSection bales(FormInstance instance) =>
        (instance.formSection.element('main') as Section).element('bales')
            as RepeatSection;

    test(
        'a record sent, then changed and kept as a draft: the codes it held '
        'are not judged, in its controls, in a row not open and in a row '
        'opened; a code changed is', () async {
      final instance = await open(InstanceSyncStatus.draft, toUpdate: true);
      final control = instance.form.control('main.pallet');

      expect(control.enabled, isTrue, reason: 'the person may edit it');
      expect(control.errors, isEmpty, reason: 'the control');
      expect(pallet(instance).hasErrors, isFalse, reason: 'the field');
      final row = bales(instance).elements.single;
      expect(row.element('code').hasErrors, isFalse, reason: 'a row not open');
      instance.materializeRepeatItem(row);
      expect(row.element('code').hasErrors, isFalse, reason: 'a row opened');
      expect(instance.formSection.hasErrors, isFalse,
          reason: 'it can be made final');

      pallet(instance).updateValue(otherBaleNumberStrip);
      expect(control.errors, contains(StoredCodeValidator.errorKey),
          reason: 'a code the server does not hold');
    });

    test(
        'a record sent, made final under 6.1.x and refused by the upload '
        'with E4130: as it opens, its codes are judged', () async {
      final instance = await open(InstanceSyncStatus.finalized,
          toUpdate: true,
          refusedWith: 'E4130: The code in `code` (row 1 of `bales`) is not '
              'accepted: it is not a code the label holds');
      final stored = await db.dataInstancesDao.getById('submission-1');
      expect(stored!.syncState, InstanceSyncStatus.refused);

      expect(bales(instance).elements.single.element('code').errors,
          contains(StoredCodeValidator.errorKey),
          reason: 'the code the server refused');
      expect(instance.form.control('main.pallet').errors,
          contains(StoredCodeValidator.errorKey));
    });

    test('a draft never sent: its codes are judged, in its controls too',
        () async {
      final instance = await open(InstanceSyncStatus.draft, toUpdate: false);

      expect(instance.form.control('main.pallet').errors,
          contains(StoredCodeValidator.errorKey));
      expect(bales(instance).elements.single.element('code').hasErrors, isTrue);
    });
  });

  test('closing a form scope runs its registered disposers', () async {
    var disposed = false;
    await appLocator.pushNewScopeAsync(
      scopeName: 'submission-1',
      init: (getIt) async {
        getIt.registerSingleton<_DisposableMarker>(
          _DisposableMarker(),
          dispose: (_) {
            disposed = true;
          },
        );
      },
    );

    await closeFormScope('submission-1');

    expect(appLocator.hasScope('submission-1'), isFalse);
    expect(disposed, isTrue);
  });
}

class _DisposableMarker {}

class _RecordingNavigation extends NavigationService {
  final replacedWith = <String>[];

  @override
  Future<T?>? replaceWith<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    RouteTransitionsBuilder? transition,
  }) {
    replacedWith.add(routeName);
    return Future<T?>.value();
  }
}
