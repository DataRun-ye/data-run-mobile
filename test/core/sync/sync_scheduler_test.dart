import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync/sync_scheduler.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When a sync is due at app start: online, and the server's
/// `syncIntervalHours` (24 by default) since the last successful sync. The
/// phone has no interval of its own.
void main() {
  const session = UserSession(
    id: 'user-1',
    username: 'field-user',
    activated: true,
    authorities: ['ROLE_USER'],
    activityUIDs: [],
    userTeamsUIDs: [],
    managedTeamsUIDs: [],
    userGroupsUIDs: [],
    userFormsUIDs: [],
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> lastSyncedAgo(Duration ago) => Future.wait([
        prefs.setBool('${SyncMetadataRepository.SYNC_DONE}:field-user', true),
        prefs.setInt('${SyncMetadataRepository.LAST_SYNC_TIME}:field-user',
            DateTime.now().subtract(ago).millisecondsSinceEpoch),
      ]);

  SyncScheduler scheduler({bool online = true}) => SyncScheduler(
        metadataRepo: SyncMetadataRepository.forSession(prefs, () => session),
        connectivity: _Connectivity(online),
        settings: AppSettingsStore.forSession(prefs, () => session),
      );

  test('a day after the last sync, a sync is due by default', () async {
    await lastSyncedAgo(const Duration(hours: 25));
    expect(await scheduler().shouldSync(), isTrue);

    await lastSyncedAgo(const Duration(hours: 23));
    expect(await scheduler().shouldSync(), isFalse);
  });

  test('the server\'s interval decides, never a choice kept on the phone',
      () async {
    // What the Settings screen's dropdown kept before 6.1.3: 15 days.
    await prefs.setInt('sync_interval', 15 * 24 * 60 * 60 * 1000);
    await AppSettingsStore.forSession(prefs, () => session)
        .keep({'syncIntervalHours': 6});

    await lastSyncedAgo(const Duration(hours: 7));
    expect(await scheduler().shouldSync(), isTrue);

    await lastSyncedAgo(const Duration(hours: 5));
    expect(await scheduler().shouldSync(), isFalse);
  });

  test('a successful sync forgets the interval the phone kept up to 6.1.2',
      () async {
    await prefs.setInt('sync_interval', 15 * 24 * 60 * 60 * 1000);

    await SyncMetadataRepository.forSession(prefs, () => session)
        .recordSuccessfulSync();

    expect(prefs.containsKey('sync_interval'), isFalse);
  });

  test('offline, nothing is due; before the first sync, one is', () async {
    await lastSyncedAgo(const Duration(days: 3));
    expect(await scheduler(online: false).shouldSync(), isFalse);

    await prefs.clear();
    expect(await scheduler().shouldSync(), isTrue);
  });
}

class _Connectivity implements ConnectivityService {
  _Connectivity(this.online);

  final bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
