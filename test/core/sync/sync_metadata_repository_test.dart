import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/readers/form_template_versions_reader.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const real = UserSession(
    id: 'user-1',
    username: 'field-user',
    userTeamsUIDs: ['team-1'],
  );
  final practice = real.asPractice(DateTime(2026, 11, 19, 8));

  late SharedPreferences prefs;

  SyncMetadataRepository repositoryFor(UserSession? session) =>
      SyncMetadataRepository.forSession(prefs, () => session);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('a practice sync is remembered for practice only', () async {
    await repositoryFor(practice).recordRunEnd(SyncRunOutcome.complete);

    expect(repositoryFor(practice).isInitialSyncDone, isTrue,
        reason: 'reopening practice must not sync again');
    expect(repositoryFor(practice).lastSyncTime, isNotNull);
    expect(repositoryFor(real).isInitialSyncDone, isFalse,
        reason: 'the real session must still sync on its own');
    expect(repositoryFor(real).lastSyncTime, isNull);
  });

  test('a real sync does not mark practice as synced', () async {
    await repositoryFor(real).recordRunEnd(SyncRunOutcome.complete);

    expect(repositoryFor(real).isInitialSyncDone, isTrue);
    expect(repositoryFor(real).lastSyncTime, isNotNull);
    expect(repositoryFor(practice).isInitialSyncDone, isFalse);
  });

  test('a real session keeps the sync recorded before 6.1.1', () async {
    final recorded = DateTime(2026, 11, 18, 21).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      SyncMetadataRepository.SYNC_DONE: true,
      SyncMetadataRepository.LAST_SYNC_TIME: recorded,
    });
    prefs = await SharedPreferences.getInstance();

    expect(repositoryFor(real).isInitialSyncDone, isTrue,
        reason: 'updating the app must not force a sync');
    expect(repositoryFor(real).getLastSyncTimeMillis(), recorded);
    expect(repositoryFor(practice).isInitialSyncDone, isFalse,
        reason: 'the phone-wide values were written by real sessions');
    expect(repositoryFor(practice).lastSyncTime, isNull);
  });

  test('clearing a session makes it sync again', () async {
    await repositoryFor(practice).recordRunEnd(SyncRunOutcome.complete);
    await repositoryFor(real).recordRunEnd(SyncRunOutcome.complete);

    await repositoryFor(practice).clearSession(practice.localId);

    expect(repositoryFor(practice).isInitialSyncDone, isFalse);
    expect(repositoryFor(practice).lastSyncTime, isNull);
    expect(repositoryFor(real).isInitialSyncDone, isTrue,
        reason: 'only the cleared session forgets');
  });

  test('without a session nothing counts as synced', () async {
    await repositoryFor(null).recordRunEnd(SyncRunOutcome.complete);

    expect(repositoryFor(null).isInitialSyncDone, isFalse);
    expect(repositoryFor(null).lastSyncTime, isNull);
    expect(repositoryFor(real).isInitialSyncDone, isFalse);
  });

  group('the format the form versions are stored in', () {
    const forms = FormTemplateVersionsReader.storedBy;
    const all = [forms, 'teams'];

    test('the forms\' step stores the versions', () {
      expect(DataFormTemplateDatasource().resourceName, forms);
    });

    test(
        'versions an app up to 6.1.3 stored, which kept no format, are '
        'behind: they lack a scanned-code field\'s scan', () async {
      await repositoryFor(real).recordRunEnd(SyncRunOutcome.complete);
      expect(repositoryFor(real).formVersionsBehind, isTrue);
    });

    test('a run in which the forms\' step succeeded records this app\'s',
        () async {
      await repositoryFor(real)
          .recordResources(all: all, ran: all, succeeded: {forms});
      expect(repositoryFor(real).formVersionsBehind, isFalse);
      expect(
          prefs.getInt('${SyncMetadataRepository.FORM_VERSIONS_FORMAT}:'
              '${real.localId}'),
          FormTemplateVersionsReader.storedFormat);
    });

    test('a run in which the forms\' step failed records nothing', () async {
      await repositoryFor(real)
          .recordResources(all: all, ran: all, succeeded: {'teams'});
      expect(repositoryFor(real).formVersionsBehind, isTrue);
    });

    test('kept per session, and forgotten with it', () async {
      await repositoryFor(practice)
          .recordResources(all: all, ran: all, succeeded: {forms});
      expect(repositoryFor(practice).formVersionsBehind, isFalse);
      expect(repositoryFor(real).formVersionsBehind, isTrue);

      await repositoryFor(practice).clearSession(practice.localId);
      expect(repositoryFor(practice).formVersionsBehind, isTrue);
    });
  });
}
