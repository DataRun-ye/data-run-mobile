import 'package:built_collection/built_collection.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/element_instance/display_value_lookup.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/features/form/application/map_value_to_display.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators, ComparableExpr, Value;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Builders for tests of a form's records: what the phone stores and the
/// screens that read it. Every form, village, team, label and value they make
/// is invented.

const testActivity = 'activity-1';

/// A field as the server emits it, under the section at [parentPath]. The
/// summary marker is `showInSummary` alone.
Map<String, dynamic> testField(
  String id,
  String name,
  String type,
  String parentPath,
  String label, {
  String? optionSet,
  bool showInSummary = true,
  Map<String, dynamic>? properties,
}) =>
    {
      'id': id,
      'name': name,
      'type': type,
      'parent': parentPath.split('.').last,
      'path': '$parentPath.$id',
      'label': {'en': label, 'ar': label},
      'showInSummary': showInSummary,
      'mandatory': false,
      if (optionSet != null) 'optionSet': optionSet,
      if (properties != null) 'properties': properties,
    };

/// A section at [path]; its name is the path's last segment.
Map<String, dynamic> testSection(
  String path, {
  bool repeatable = false,
  int order = 1,
  String? label,
}) {
  final segments = path.split('.');
  return {
    'id': segments.last,
    'name': segments.last,
    'path': path,
    if (segments.length > 1) 'parent': segments[segments.length - 2],
    if (repeatable) 'repeatable': true,
    'order': order,
    if (label != null) 'label': {'en': label, 'ar': label},
  };
}

String testVersionId(String formId, int version) => '$formId-v$version';

/// Stores [version] of a form through the app's own converter, as the latest
/// version when it is the highest so far, and returns the model the records
/// screens build from what was stored.
Future<FormTemplateModel> storeTestForm(
  AppDatabase db,
  String formId, {
  required List<Map<String, dynamic>> fields,
  required List<Map<String, dynamic>> sections,
  int version = 1,
  String? label,
}) async {
  final versionId = testVersionId(formId, version);
  await db.transaction(() async {
    final newest = await (db.select(db.formTemplateVersions)
          ..where((v) =>
              v.template.equals(formId) &
              v.versionNumber.isBiggerOrEqualValue(version)))
        .get();
    if (newest.isEmpty) {
      await db.into(db.formTemplates).insertOnConflictUpdate(
            FormTemplatesCompanion.insert(
              id: formId,
              name: formId,
              label: label == null
                  ? const Value.absent()
                  : Value({'en': label, 'ar': label}),
            ),
          );
    }
    await db.into(db.formTemplateVersions).insert(
          FormTemplateVersionsCompanion.insert(
            id: versionId,
            template: formId,
            versionNumber: version,
            fields: fields.map(Template.fromJsonFactory).toList(),
            sections: sections.map(Template.fromJsonFactory).toList(),
          ),
        );
  });

  final stored = await (db.select(db.formTemplateVersions)
        ..where((v) => v.id.equals(versionId)))
      .getSingle();
  return FormTemplateModel(
    id: formId,
    name: formId,
    label: label == null ? null : {'en': label, 'ar': label},
    versionUid: stored.id,
    versionNumber: stored.versionNumber,
    fields: BuiltList<Template>(stored.fields),
    sections: BuiltList<Template>(stored.sections),
  );
}

/// Stores a village (org unit) and the assignment of [team] to it.
Future<void> storeTestAssignment(
  AppDatabase db, {
  required String assignment,
  required String orgUnit,
  String? orgUnitName,
  String? orgUnitCode,
  String team = 'team-1',
  String activity = testActivity,
  bool disabled = false,
}) async {
  await db.into(db.orgUnits).insertOnConflictUpdate(OrgUnitsCompanion.insert(
        id: orgUnit,
        name: orgUnitName ?? 'Org unit',
        code: Value(orgUnitCode),
        path: orgUnit,
        level: 1,
      ));
  await db.into(db.assignments).insert(AssignmentsCompanion.insert(
        id: assignment,
        activity: activity,
        team: team,
        orgUnit: orgUnit,
        disabled: Value(disabled),
      ));
}

/// Grants [formId] on each of [assignments] to add a record, and to edit a
/// sent one when [canEditSubmissions], as the server sends a team's form
/// permissions.
Future<void> grantTestForm(
    AppDatabase db, String formId, Iterable<String> assignments,
    {bool canEditSubmissions = false}) async {
  for (final assignment in assignments) {
    await db.into(db.assignmentForms).insert(AssignmentFormsCompanion.insert(
          assignment: assignment,
          form: formId,
          canAddSubmissions: const Value(true),
          canEditSubmissions:
              canEditSubmissions ? const Value(true) : const Value.absent(),
        ));
  }
}

/// Stores one of the user's own teams.
Future<void> storeTestTeam(
  AppDatabase db,
  String team, {
  String? code,
  String activity = testActivity,
}) =>
    db.into(db.teams).insert(TeamsCompanion.insert(
          id: team,
          activity: activity,
          code: Value(code),
        ));

/// Stores one record of version [version] of [formId].
Future<void> storeTestRecord(
  AppDatabase db, {
  required String id,
  required String formId,
  required String assignment,
  required Map<String, dynamic> data,
  int version = 1,
  InstanceSyncStatus state = InstanceSyncStatus.draft,
  DateTime? createdDate,
}) =>
    db.into(db.dataInstances).insert(DataInstancesCompanion.insert(
          id: id,
          formTemplate: formId,
          templateVersion: testVersionId(formId, version),
          assignment: Value(assignment),
          createdDate: Value(createdDate ?? DateTime.utc(2026, 5, 1)),
          formData: Value(data),
          syncState: state,
          isToUpdate: state == InstanceSyncStatus.synced,
        ));

/// Stores an option set whose options carry [labelsByCode], in that order,
/// with each label in both languages.
Future<void> storeTestOptionSet(
  AppDatabase db,
  String optionSet,
  Map<String, String> labelsByCode, {
  List<String> languages = const ['en', 'ar'],
}) async {
  await db
      .into(db.dataOptionSets)
      .insert(DataOptionSetsCompanion.insert(id: optionSet));
  var order = 0;
  for (final MapEntry(key: code, value: label) in labelsByCode.entries) {
    await db.into(db.dataOptions).insert(DataOptionsCompanion.insert(
          id: '$optionSet-$code',
          name: code,
          code: code,
          optionSet: optionSet,
          order: Value(order++),
          label: Value({for (final language in languages) language: label}),
        ));
  }
}

/// Registers what the records screens read from the locator, over [db].
Future<void> registerRecordsServices(AppDatabase db) async {
  final prefs = await SharedPreferences.getInstance();
  appLocator
    ..registerSingleton<AppDatabase>(db)
    ..registerSingleton<SharedPreferences>(prefs)
    // The session's sync, idle, and its records: the screens that follow
    // it find them.
    ..registerSingleton<SyncManager>(idleSessionSync(prefs))
    ..registerSingleton<SyncMetadataRepository>(
        SyncMetadataRepository.forSession(prefs, () => testSession))
    ..registerSingleton<MapValueToDisplay>(
        MapValueToDisplay(lookup: DisplayValueLookup()))
    ..registerSingleton<SubmissionTableService>(recordsTableOf(db));
}

/// The records table's service over [db], as the records screen holds it;
/// it sends nothing.
SubmissionTableService recordsTableOf(AppDatabase db) =>
    SubmissionTableService(
      database: db,
      uploadService: SubmissionUploadService(
        database: db,
        apiClient: UnusedHttpClient(),
        operationTracker: SessionOperationTracker(),
      ),
    );

/// A session's sync with no resource, for the screens that follow the
/// session's sync and are not tested for it.
SyncManager idleSessionSync(SharedPreferences prefs) => SyncManager(
      operationTracker: SessionOperationTracker(),
      settings: _UnusedSettings(),
      metadata: SyncMetadataRepository.forSession(prefs, () => testSession),
      resources: const [],
    );

class _UnusedSettings implements AppSettingsReader {
  @override
  Future<void> refresh() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The session the settings of [keepTestSettings] are kept for.
const testSession = UserSession(
  id: 'user-1',
  username: 'test-user',
  userTeamsUIDs: ['team-1'],
);

/// Keeps [answer] as the server's settings answer ([AppSettingsStore]) for
/// [testSession], and registers that store, so the screens read it.
Future<void> keepTestSettings(Map<String, dynamic> answer) async {
  final store = AppSettingsStore.forSession(
      await SharedPreferences.getInstance(), () => testSession);
  await store.keep(answer);
  if (appLocator.isRegistered<AppSettingsStore>()) {
    await appLocator.unregister<AppSettingsStore>();
  }
  appLocator.registerSingleton<AppSettingsStore>(store);
}

/// Pumps [home] in the app's localizations, on a [screen] sized phone, in
/// [theme]: the app's own light theme unless given ([appTheme]), never a
/// plain one.
Future<void> pumpRecordsScreen(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('en'),
  Size screen = const Size(1280, 800),
  List<Override> overrides = const [],
  bool settle = true,
  ThemeData? theme,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = screen * 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        theme: theme ?? appTheme(),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: home,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Unmounts the screen so its database streams close within the test.
Future<void> unmountRecordsScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
}

bool isOnScreen(WidgetTester tester, Finder finder, Size screen) {
  final box = tester.getRect(finder.first);
  final visible = Offset.zero & screen;
  return visible.contains(box.topLeft) &&
      visible.contains(box.bottomRight - const Offset(0.01, 0.01));
}

class UnusedHttpClient extends HttpClient<dynamic> {
  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) {
    throw UnimplementedError('The records screens do not upload');
  }
}
