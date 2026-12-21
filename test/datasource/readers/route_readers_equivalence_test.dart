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
///
/// Then a second sync over stored rows (group "a second sync"): over what
/// the old readers stored, a changed answer leaves every column a feature
/// uses as a first store of that answer by the old readers would, so
/// nothing stays stale; but where the contract keeps a stored copy on
/// purpose (a set sent without options, a team without its managed teams'
/// list), and the columns no feature reads, which hold placeholders.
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

  group('a second sync, over what the old readers stored', () {
    /// Stores [rows] into [table] of the "now" database, as the old
    /// BaseDataSource did: the phone's rows before 6.1.3's readers.
    Future<void> storeNow<T extends Table, D extends DataClass>(
      TableInfo<T, D> Function(AppDatabase) table,
      Iterable<Insertable<D>> rows,
    ) =>
        now.batch((b) => b.insertAllOnConflictUpdate(table(now), rows));

    Future<List<Object?>> column<T extends Table, D extends DataClass>(
      TableInfo<T, D> Function(AppDatabase) table,
      Object? Function(D row) value,
    ) async =>
        [for (final row in await now.select(table(now)).get()) value(row)];

    test(
        'activities: a name changed; the project, unread, holds its '
        'placeholder', () async {
      final first = sampleAnswer('activities');
      await storeNow((db) => db.activities,
          itemsOf(first, 'activities').map(LegacyReaders.activity));
      final answer = sampleAnswer('activities');
      itemsOf(answer, 'activities').first['name'] = 'ITN campaign, phase 2';

      await syncNow(ActivityDatasource.new, {'activities': answer});

      await storeBefore((db) => db.activities,
          itemsOf(answer, 'activities').map(LegacyReaders.activity));
      await expectSameColumns(
          (db) => db.activities, {'id', 'name', 'disabled'});
      expect(
          await column((db) => db.activities, (row) => row.project), ['', '']);
    });

    test(
        'orgUnits: a name changed, a code and a parent the server cleared '
        '(absent: cleared)', () async {
      final first = sampleAnswer('orgUnits');
      await storeNow((db) => db.orgUnits,
          itemsOf(first, 'orgUnits').map(LegacyReaders.orgUnit));
      final answer = sampleAnswer('orgUnits');
      final places = itemsOf(answer, 'orgUnits');
      places.first['name'] = 'District 40, renamed';
      places[1]
        ..remove('code')
        ..remove('parent');

      await syncNow(OrgUnitDatasource.new, {'orgUnits': answer});

      await storeBefore((db) => db.orgUnits, places.map(LegacyReaders.orgUnit));
      await expectSameColumns((db) => db.orgUnits,
          {'id', 'name', 'code', 'label', 'path', 'level', 'parent'});
    });

    test(
        'optionSets: a set restored (deletedAt absent), an option renamed; '
        'a set sent without options keeps its stored ones; the set\'s name, '
        'unread, holds its placeholder', () async {
      final first = sampleAnswer('optionSets');
      final firstSets = itemsOf(first, 'optionSets');
      await storeNow(
          (db) => db.dataOptionSets, firstSets.map(LegacyReaders.optionSet));
      await storeNow((db) => db.dataOptions, LegacyReaders.options(firstSets));
      final answer = sampleAnswer('optionSets');
      final sets = itemsOf(answer, 'optionSets');
      sets.first['options'] = <Object?>[];
      sets[1].remove('deletedAt');
      ((sets[1]['options'] as List).first as Map<String, dynamic>)['name'] =
          'Refused to answer';

      await syncNow(OptionSetDatasource.new, {'optionSets': answer});

      await storeBefore(
          (db) => db.dataOptionSets, sets.map(LegacyReaders.optionSet));
      await storeBefore((db) => db.dataOptions, [
        ...LegacyReaders.options([firstSets.first]),
        ...LegacyReaders.options([sets[1]]),
      ]);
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
      expect(
          await column((db) => db.dataOptionSets, (row) => row.name), ['', '']);
    });

    test(
        'formTemplates: a label changed, a description the server cleared; '
        'the versionNumber, unread, holds its placeholder', () async {
      final first = sampleAnswer('formTemplates');
      await storeNow((db) => db.formTemplates,
          itemsOf(first, 'formTemplates').map(LegacyReaders.formTemplate));
      final answer = sampleAnswer('formTemplates');
      final forms = itemsOf(answer, 'formTemplates');
      forms.first
        ..['label'] = {'ar': 'توزيع', 'en': 'Distribution'}
        ..remove('description');

      await syncNow(DataFormTemplateDatasource.new, {
        'formTemplates': answer,
        'formTemplateVersions': sampleAnswer('formTemplateVersions'),
      });

      await storeBefore(
          (db) => db.formTemplates, forms.map(LegacyReaders.formTemplate));
      await expectSameColumns((db) => db.formTemplates,
          {'id', 'versionUid', 'name', 'label', 'description'});
      expect(await column((db) => db.formTemplates, (row) => row.versionNumber),
          [0, 0]);
    });

    test(
        'teams: a code the server cleared, a team enabled; a team sent '
        'without its managed teams\' list keeps its stored ones, a team '
        'sent with [] manages none', () async {
      final first = sampleAnswer('teams');
      final firstTeams = itemsOf(first, 'teams');
      await storeNow((db) => db.teams, firstTeams.map(LegacyReaders.team));
      await storeNow(
          (db) => db.managedTeams, LegacyReaders.managedTeams(firstTeams));
      final answer = sampleAnswer('teams');
      final teams = itemsOf(answer, 'teams');
      teams.first['managedTeams'] = null;
      teams[1].remove('code');
      teams[2]
        ..['disabled'] = false
        ..['managedTeams'] = [
          {
            'id': '01JF00000000000000000TM017',
            'uid': 'Tm00000017g',
            'code': '17',
          },
        ];

      await syncNow(TeamDatasource.new, {'teams': answer});

      await storeBefore((db) => db.teams, teams.map(LegacyReaders.team));
      await storeBefore((db) => db.managedTeams, [
        ...LegacyReaders.managedTeams([firstTeams.first]),
        ...LegacyReaders.managedTeams(teams.skip(1).toList()),
      ]);
      await expectSameColumns(
          (db) => db.teams, {'id', 'code', 'activity', 'disabled'});
      await expectSameColumns((db) => db.managedTeams,
          {'id', 'code', 'activity', 'managedBy', 'uid'});
    });

    test(
        'formPermissions, projects, ouLevels: the same rows; their unread '
        'columns hold placeholders', () async {
      final permissions = sampleAnswer('formPermissions');
      final projects = sampleAnswer('projects');
      final levels = sampleAnswer('ouLevels');
      await storeNow(
          (db) => db.userFormPermissions,
          itemsOf(permissions, 'formPermissions')
              .map(LegacyReaders.formPermission));
      await storeNow((db) => db.projects,
          itemsOf(projects, 'projects').map(LegacyReaders.project));
      await storeNow((db) => db.ouLevels,
          itemsOf(levels, 'ouLevels').map(LegacyReaders.ouLevel));

      await syncNow(
          UserFormAccessesDatasource.new, {'formPermissions': permissions});
      await syncNow(ProjectDatasource.new, {'projects': projects});
      await syncNow(OuLevelDatasource.new, {'ouLevels': levels});

      await storeBefore(
          (db) => db.userFormPermissions,
          itemsOf(permissions, 'formPermissions')
              .map(LegacyReaders.formPermission));
      await expectSameColumns((db) => db.userFormPermissions, {'team', 'form'});
      expect(
          await column(
              (db) => db.userFormPermissions, (row) => row.permissions),
          [isEmpty, isEmpty]);
      expect(await column((db) => db.projects, (row) => row.name), ['', '']);
      expect(
          await column(
              (db) => db.ouLevels, (row) => '${row.name} ${row.level}'),
          [' 0', ' 0']);
    });

    test(
        'assignments and their grants: a place changed; a grant changed, '
        'an assignment now granted nothing', () async {
      final first = sampleAnswer('assignments');
      final firstGrants = sampleAnswer('assignmentForms');
      await storeNow((db) => db.assignments,
          itemsOf(first, 'assignments').map(LegacyReaders.assignment));
      await storeNow((db) => db.assignmentForms,
          LegacyReaders.assignmentForms(itemsOf(firstGrants, 'assignments')));
      final answer = sampleAnswer('assignments');
      (itemsOf(answer, 'assignments')[1]['orgUnit']
          as Map<String, dynamic>)['uid'] = 'Ou00000003c';
      final grants = sampleAnswer('assignmentForms');
      final records = itemsOf(grants, 'assignments');
      records.first['accessibleForms'] = <Object?>[];
      ((records[1]['accessibleForms'] as List).first
          as Map<String, dynamic>)['canAddSubmissions'] = true;

      await syncNow(AssignmentDatasource.new, {
        'assignments?': answer,
        'assignments/forms': grants,
      });

      await storeBefore((db) => db.assignments,
          itemsOf(answer, 'assignments').map(LegacyReaders.assignment));
      await storeBefore(
          (db) => db.assignmentForms, LegacyReaders.assignmentForms(records));
      await expectSameColumns((db) => db.assignments,
          {'id', 'activity', 'team', 'orgUnit', 'instanceDate', 'disabled'});
      await expectSameColumns((db) => db.assignmentForms,
          {'assignment', 'form', 'canAddSubmissions', 'canEditSubmissions'});
    });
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
