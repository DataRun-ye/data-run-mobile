import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/activity_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/option_set_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/org_unit_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// The optional values the readers read, over what a first sync stored
/// (03-config-fetching.md, "The Consumer Contract"): a key absent from the
/// answer is the server's null (its Jackson leaves nulls out), so what is
/// stored is cleared; a key present but unreadable keeps the stored value,
/// and is reported.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase database;

  setUp(() => database = memoryDatabase('optional-values'));

  tearDown(() async {
    await database.close();
    await appLocator.reset();
  });

  /// Syncs [sample] as the server sent it, then as [change] makes it.
  Future<SyncOutcome> resync(
    String sample,
    AbstractDatasource<dynamic> Function() resource,
    Map<String, Object?> Function(Map<String, dynamic> answer) answers,
    void Function(List<Map<String, dynamic>> rows) change,
  ) async {
    await syncResource(database, resource, answers(sampleAnswer(sample)));
    final answer = sampleAnswer(sample);
    change(itemsOf(answer, sample));
    return syncResource(database, resource, answers(answer));
  }

  Map<String, Object?> forms(Map<String, dynamic> answer) => {
        'formTemplates': answer,
        'formTemplateVersions': sampleAnswer('formTemplateVersions'),
      };

  Future<OrgUnit> place() => (database.select(database.orgUnits)
        ..where((row) => row.id.equals('Ou00000001a')))
      .getSingle();
  Future<DataOptionSet> deletedSet() =>
      (database.select(database.dataOptionSets)
            ..where((row) => row.id.equals('OSet000002b')))
          .getSingle();
  Future<FormTemplate> form() => (database.select(database.formTemplates)
        ..where((row) => row.id.equals('Frm0000001a')))
      .getSingle();
  Future<Team> team(String id) =>
      (database.select(database.teams)..where((row) => row.id.equals(id)))
          .getSingle();
  Future<Activity> activity() => (database.select(database.activities)
        ..where((row) => row.id.equals('Act0000002b')))
      .getSingle();

  group('absent: cleared', () {
    test('a place\'s code and parent', () async {
      final outcome = await resync(
          'orgUnits',
          OrgUnitDatasource.new,
          (a) => {'orgUnits': a},
          (rows) => rows[1]
            ..remove('code')
            ..remove('parent'));

      final stored = await place();
      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect([stored.code, stored.parent], [null, null]);
    });

    test('an option set\'s deletedAt: the set restored', () async {
      final outcome = await resync('optionSets', OptionSetDatasource.new,
          (a) => {'optionSets': a}, (rows) => rows[1].remove('deletedAt'));

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await deletedSet()).deletedAt, isNull);
    });

    test('a form\'s description', () async {
      final outcome = await resync(
          'formTemplates',
          DataFormTemplateDatasource.new,
          forms,
          (rows) => rows.first.remove('description'));

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await form()).description, isNull);
    });

    test('a team\'s code; its disabled, and its activity\'s: enabled',
        () async {
      final outcome = await resync(
          'teams', TeamDatasource.new, (a) => {'teams': a}, (rows) {
        rows.first.remove('code');
        rows[1].remove('disabled');
        (rows[1]['activity'] as Map<String, dynamic>).remove('disabled');
      });

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await team('Tm00000001a')).code, isNull);
      expect((await team('Tm00000014d')).disabled, isFalse);
    });

    test('an activity\'s disabled: enabled', () async {
      final outcome = await resync('activities', ActivityDatasource.new,
          (a) => {'activities': a}, (rows) => rows[1].remove('disabled'));

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await activity()).disabled, isFalse);
    });
  });

  group('present but unreadable: kept, reported', () {
    test('a place\'s code, parent (a lazy proxy\'s shape) and label', () async {
      final outcome = await resync(
          'orgUnits',
          OrgUnitDatasource.new,
          (a) => {'orgUnits': a},
          (rows) => rows[1]
            ..['code'] = 4001
            ..['parent'] = {'id': '01JF00000000000000000OU001'}
            ..['label'] = 'Place 4001');

      final stored = await place();
      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect([
        stored.code,
        stored.parent,
        stored.label
      ], [
        '4001',
        'Ou00000000r',
        {'ar': 'قرية ٤٠٠١', 'en': 'Place 4001'},
      ]);
      expect(outcome.log.droppedValues, 3, reason: outcome.log.summary());
    });

    test('an option set\'s deletedAt', () async {
      final outcome = await resync(
          'optionSets',
          OptionSetDatasource.new,
          (a) => {'optionSets': a},
          (rows) => rows[1]['deletedAt'] = 'not a time');

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await deletedSet()).deletedAt,
          DateTime.parse('2026-10-01T08:00:00Z'));
      expect(outcome.log.droppedValues, 1, reason: outcome.log.summary());
    });

    test('a form\'s description and label', () async {
      final outcome = await resync(
          'formTemplates',
          DataFormTemplateDatasource.new,
          forms,
          (rows) => rows.first
            ..['description'] = 7
            ..['label'] = 'ITN distribution');

      final stored = await form();
      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect([
        stored.description,
        stored.label
      ], [
        'Household visit',
        {'ar': 'توزيع الناموسيات', 'en': 'ITN distribution'},
      ]);
      expect(outcome.log.droppedValues, 2, reason: outcome.log.summary());
    });

    test('a team\'s code; its disabled, its activity\'s enabled', () async {
      final outcome = await resync(
          'teams', TeamDatasource.new, (a) => {'teams': a}, (rows) {
        rows.first['code'] = 1;
        rows[1]['disabled'] = 'yes';
        (rows[1]['activity'] as Map<String, dynamic>)['disabled'] = false;
      });

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await team('Tm00000001a')).code, '1');
      expect((await team('Tm00000014d')).disabled, isTrue);
      expect(outcome.log.droppedValues, 2, reason: outcome.log.summary());
    });

    test('an activity\'s disabled', () async {
      final outcome = await resync('activities', ActivityDatasource.new,
          (a) => {'activities': a}, (rows) => rows[1]['disabled'] = 'yes');

      expect(outcome.state, SyncProgressState.SUCCEEDED);
      expect((await activity()).disabled, isTrue);
      expect(outcome.log.droppedValues, 1, reason: outcome.log.summary());
    });
  });
}
