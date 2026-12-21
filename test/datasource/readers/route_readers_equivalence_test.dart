import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/reference_entries_reader.dart';
import 'package:datarunmobile/datasource/readers/session_readers.dart';
import 'package:datarunmobile/datasource/remote_data_sources/activity_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/option_set_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/org_unit_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/ou_level_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/project_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/user_form_permission_datasource.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'legacy_readers.dart';
import 'route_harness.dart';

/// For each route the sync reads, today's readers (frozen in
/// legacy_readers.dart, as at 899bbb9f) and the route readers store the
/// same values in every column a feature uses, from the route's sample
/// answer (test/fixtures/server_answers). The columns are those a feature
/// reads (03-config-fetching.md, "The Consumer Contract"); a column no
/// feature reads may differ. For projects, ouLevels and formPermissions no
/// feature reads any: the same rows are stored, by their keys.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase now;
  late AppDatabase before;

  setUp(() {
    now = memoryDatabase('readers-now');
    before = memoryDatabase('readers-before');
  });

  tearDown(() async {
    await now.close();
    await before.close();
    await appLocator.reset();
  });

  /// Stores [rows] into [table] of the "before" database, as the old
  /// BaseDataSource did.
  Future<void> storeBefore<T extends Table, D extends DataClass>(
    TableInfo<T, D> Function(AppDatabase) table,
    Iterable<Insertable<D>> rows,
  ) =>
      before.batch((b) => b.insertAllOnConflictUpdate(table(before), rows));

  Future<void> expectSameColumns<T extends Table, D extends DataClass>(
    TableInfo<T, D> Function(AppDatabase) table,
    Set<String> columns,
  ) async {
    final stored = await now.select(table(now)).get();
    expect(stored, isNotEmpty);
    expect(
      columnsOf(stored, columns),
      columnsOf(await before.select(table(before)).get(), columns),
    );
  }

  Future<void> syncNow(
    AbstractDatasource<dynamic> Function() resource,
    Map<String, Object?> answers,
  ) =>
      syncResource(now, resource, answers);

  test('projects: the same rows', () async {
    final answer = sampleAnswer('projects');
    await syncNow(ProjectDatasource.new, {'projects': answer});
    await storeBefore((db) => db.projects,
        itemsOf(answer, 'projects').map(LegacyReaders.project));
    await expectSameColumns((db) => db.projects, {'id'});
  });

  test('activities: id, name, disabled', () async {
    final answer = sampleAnswer('activities');
    await syncNow(ActivityDatasource.new, {'activities': answer});
    await storeBefore((db) => db.activities,
        itemsOf(answer, 'activities').map(LegacyReaders.activity));
    await expectSameColumns((db) => db.activities, {'id', 'name', 'disabled'});
  });

  test('ouLevels: the same rows', () async {
    final answer = sampleAnswer('ouLevels');
    await syncNow(OuLevelDatasource.new, {'ouLevels': answer});
    await storeBefore((db) => db.ouLevels,
        itemsOf(answer, 'ouLevels').map(LegacyReaders.ouLevel));
    await expectSameColumns((db) => db.ouLevels, {'id'});
  });

  test('orgUnits: id, name, code, label, path, level, parent', () async {
    final answer = sampleAnswer('orgUnits');
    await syncNow(OrgUnitDatasource.new, {'orgUnits': answer});
    await storeBefore((db) => db.orgUnits,
        itemsOf(answer, 'orgUnits').map(LegacyReaders.orgUnit));
    await expectSameColumns((db) => db.orgUnits,
        {'id', 'name', 'code', 'label', 'path', 'level', 'parent'});
  });

  test(
      'optionSets: the set\'s id and deletedAt; the options\' id, optionSet, '
      'code, name, label, order, deletedAt', () async {
    final answer = sampleAnswer('optionSets');
    final sets = itemsOf(answer, 'optionSets');
    await syncNow(OptionSetDatasource.new, {'optionSets': answer});
    await storeBefore(
        (db) => db.dataOptionSets, sets.map(LegacyReaders.optionSet));
    await storeBefore((db) => db.dataOptions, LegacyReaders.options(sets));
    await expectSameColumns((db) => db.dataOptionSets, {'id', 'deletedAt'});
    await expectSameColumns((db) => db.dataOptions, {
      'id',
      'optionSet',
      'code',
      'name',
      'label',
      'order',
      'deletedAt',
    });
  });

  test(
      'formTemplates and their versions: id, versionUid, name, label, '
      'description; the versions\' id, template, versionNumber, fields, '
      'sections, options', () async {
    final templates = sampleAnswer('formTemplates');
    final versions = sampleAnswer('formTemplateVersions');
    // Today's reader throws on any field's scannedCodeProperties (every
    // version is then lost): compared without it.
    for (final version in itemsOf(versions, 'formTemplateVersions')) {
      for (final field
          in (version['fields'] as List).cast<Map<String, dynamic>>()) {
        field.remove('scannedCodeProperties');
      }
    }
    await syncNow(DataFormTemplateDatasource.new, {
      'formTemplates': templates,
      'formTemplateVersions': versions,
    });
    await storeBefore((db) => db.formTemplates,
        itemsOf(templates, 'formTemplates').map(LegacyReaders.formTemplate));
    await storeBefore(
        (db) => db.formTemplateVersions,
        itemsOf(versions, 'formTemplateVersions')
            .map(LegacyReaders.formTemplateVersion));
    await expectSameColumns((db) => db.formTemplates,
        {'id', 'versionUid', 'name', 'label', 'description'});
    await expectSameColumns((db) => db.formTemplateVersions,
        {'id', 'template', 'versionNumber', 'fields', 'sections', 'options'});
  });

  test(
      'teams: id, code, activity, disabled; the managed teams\' id, code, '
      'activity, managedBy, uid', () async {
    final answer = sampleAnswer('teams');
    final teams = itemsOf(answer, 'teams');
    await syncNow(TeamDatasource.new, {'teams': answer});
    await storeBefore((db) => db.teams, teams.map(LegacyReaders.team));
    await storeBefore(
        (db) => db.managedTeams, LegacyReaders.managedTeams(teams));
    await expectSameColumns(
        (db) => db.teams, {'id', 'code', 'activity', 'disabled'});
    await expectSameColumns((db) => db.managedTeams,
        {'id', 'code', 'activity', 'managedBy', 'uid'});
  });

  test('formPermissions: the same rows', () async {
    final answer = sampleAnswer('formPermissions');
    await syncNow(UserFormAccessesDatasource.new, {'formPermissions': answer});
    await storeBefore((db) => db.userFormPermissions,
        itemsOf(answer, 'formPermissions').map(LegacyReaders.formPermission));
    await expectSameColumns((db) => db.userFormPermissions, {'team', 'form'});
  });

  test(
      'assignments and their grants: id, activity, team, orgUnit, '
      'instanceDate, disabled; the grants\' assignment, form, '
      'canAddSubmissions, canEditSubmissions', () async {
    final answer = sampleAnswer('assignments');
    final grants = sampleAnswer('assignmentForms');
    await syncNow(AssignmentDatasource.new, {
      'assignments?': answer,
      'assignments/forms': grants,
    });
    await storeBefore((db) => db.assignments,
        itemsOf(answer, 'assignments').map(LegacyReaders.assignment));
    await storeBefore((db) => db.assignmentForms,
        LegacyReaders.assignmentForms(itemsOf(grants, 'assignments')));
    await expectSameColumns((db) => db.assignments,
        {'id', 'activity', 'team', 'orgUnit', 'instanceDate', 'disabled'});
    await expectSameColumns((db) => db.assignmentForms,
        {'assignment', 'form', 'canAddSubmissions', 'canEditSubmissions'});
  });

  test('referenceEntries: uid, orgUnitUid, displayName', () {
    final page = sampleAnswer('referenceEntries');
    final now = ReferenceEntriesReader.read(page, ReadLog()).entries;
    final before =
        itemsOf(page, 'referenceEntries').map(LegacyReaders.referenceEntry);
    expect(columnsOf(now, {'uid', 'orgUnitUid', 'displayName'}),
        columnsOf(before, {'uid', 'orgUnitUid', 'displayName'}));
  });

  test('myDetails: id, username, firstName, mobile, userTeamsUIDs', () {
    final answer = sampleAnswer('myDetails');
    final now = MyDetailsReader.read(answer, ReadLog());
    final before = LegacyReaders.myDetails(answer);
    expect(
      [now.id, now.username, now.firstName, now.mobile, now.userTeamsUIDs],
      [
        before.id,
        before.username,
        before.firstName,
        before.mobile,
        before.userTeamsUIDs,
      ],
    );
  });

  test('authenticate and refresh: accessToken, refreshToken', () {
    for (final name in ['authenticate', 'refresh']) {
      final answer = sampleAnswer(name);
      final now = SessionTokensReader.read(answer);
      final login = LegacyReaders.authenticate(answer);
      final refresh = LegacyReaders.refresh(answer);
      expect([now.accessToken, now.refreshToken],
          [login.accessToken, login.refreshToken]);
      expect([now.accessToken, now.refreshToken],
          [refresh.accessToken, refresh.refreshToken]);
    }
  });
}
