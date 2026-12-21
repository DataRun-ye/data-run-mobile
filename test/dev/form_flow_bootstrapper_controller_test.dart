import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/exception/d_exception.dart';
import 'package:datarunmobile/data/form_template_list_service.dart';
import 'package:datarunmobile/data/option_set_service.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/form_submission/application/form_flow_bootstrapper_controller.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show RouteTransitionsBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:stacked_services/stacked_services.dart';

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
