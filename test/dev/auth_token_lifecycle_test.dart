import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/auth/auth_api.dart';
import 'package:datarunmobile/core/auth/auth_failure_policy.dart';
import 'package:datarunmobile/core/auth/auth_interceptor.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/auth/auth_response.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/auth/auth_storage.dart';
import 'package:datarunmobile/core/auth/token_refresher.dart';
import 'package:datarunmobile/core/auth/token_storage.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/http/default_http_adapter.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/secure_storage/storage_service.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/user/cache_keys.dart';
import 'package:datarunmobile/core/user_session/session_storage.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/db_factory/database_factory.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show QueryExecutor, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stacked_services/stacked_services.dart';

void main() {
  // The test binding, for the phone's files directory in the practice
  // test (a channel the test answers).
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences preferences;
  late _MemoryStorageService storage;
  late TokenStorage tokenStorage;
  late SessionStorage sessionStorage;
  late AuthStorage authStorage;
  late SessionOperationTracker operationTracker;
  late _RecordingNavigationService navigationService;

  setUp(() async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    storage = _MemoryStorageService();
    tokenStorage = TokenStorage(storage: storage);
    sessionStorage = SessionStorage(storage: preferences);
    authStorage = AuthStorage(
      tokenStorage: tokenStorage,
      sessionStorage: sessionStorage,
      prefs: preferences,
    );
    operationTracker = SessionOperationTracker();
    navigationService = _RecordingNavigationService();
    appLocator.registerSingleton<NavigationService>(navigationService);
  });

  tearDown(appLocator.reset);

  AuthManager createAuthManager({
    AuthApi? authApi,
    TokenRefresher? startupTokenRefresher,
    bool isOnline = true,
  }) =>
      AuthManager(
        authStorage: authStorage,
        authApi: authApi ?? _FakeAuthApi((_) async => _newTokens),
        tokenRefresher: startupTokenRefresher ??
            TokenRefresher(
              tokenStorage,
              _FakeAuthApi((_) async => _newTokens),
            ),
        connectivityService: _FakeConnectivityService(isOnline),
        sessionOperationTracker: operationTracker,
      );

  test('logout clears active credentials but preserves the cached profile',
      () async {
    await authStorage.persistAuthenticatedSession(_userSession, _oldTokens);

    await authStorage.clearActiveUser();

    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test('only explicit authentication rejection ends a cached session', () {
    expect(isCredentialRejection(_refreshHttpError(statusCode: 401)), isTrue);
    expect(isCredentialRejection(_refreshHttpError(statusCode: 403)), isTrue);
    expect(isCredentialRejection(_refreshHttpError(statusCode: 500)), isFalse);
    expect(isCredentialRejection(_refreshHttpError()), isFalse);
  });

  test('login storage failure never opens a user database scope', () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    storage.failWriteKey = CacheKeys.getRefreshTokenKey('test-user');
    final authManager = createAuthManager(authApi: _LoginAuthApi());

    await expectLater(
      authManager.login(username: 'test-user', password: 'password'),
      throwsA(isA<StateError>()),
    );

    expect(databaseFactory.openCalls, 0);
    expect(appLocator.hasScope('test-user'), isFalse);
    expect(authManager.status, AuthStatus.unauthenticated);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test('login activation failure rolls back committed credentials', () async {
    final databaseFactory = _TestDatabaseFactory(failOpen: true);
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final authManager = createAuthManager(authApi: _LoginAuthApi());

    await expectLater(
      authManager.login(username: 'test-user', password: 'password'),
      throwsA(isA<StateError>()),
    );

    expect(databaseFactory.openCalls, 1);
    expect(appLocator.hasScope('test-user'), isFalse);
    expect(authManager.status, AuthStatus.unauthenticated);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test('successful login owns and closes one user database scope', () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final authManager = createAuthManager(authApi: _LoginAuthApi());

    final session =
        await authManager.login(username: 'test-user', password: 'password');

    expect(session, same(_userSession));
    expect(authManager.status, AuthStatus.authenticated);
    expect(appLocator.hasScope('test-user'), isTrue);
    expect(databaseFactory.openCalls, 1);
    expect(preferences.getString(CacheKeys.activeUserKey), 'test-user');
    expect(await tokenStorage.getTokens('test-user'), _loginTokens);

    await authManager.logout();

    expect(authManager.status, AuthStatus.unauthenticated);
    expect(appLocator.hasScope('test-user'), isFalse);
    expect(databaseFactory.closeForUserCalls, 1);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test(
      'a session\'s sync built while a form is open has every resource of '
      'the session', () async {
    appLocator
      ..registerSingleton<DatabaseFactory>(
        _TestDatabaseFactory(),
        dispose: (factory) => factory.close(),
      )
      ..registerSingleton<HttpClient<dynamic>>(_HeldUploadClient())
      ..registerSingleton<AppSettingsReader>(AppSettingsReader(
          _HeldUploadClient(), AppSettingsStore(preferences)))
      ..registerSingleton<SyncMetadataRepository>(
          SyncMetadataRepository(preferences));
    final authManager = createAuthManager(authApi: _LoginAuthApi());
    await authManager.login(username: 'test-user', password: 'password');
    await openFormScope('submission-1', (_) async {});
    addTearDown(() => closeFormScope('submission-1'));

    expect(appLocator<SyncManager>().totalResources, 10);

    await closeFormScope('submission-1');
    await authManager.logout();
  });

  test('concurrent refresh calls rotate and persist one token pair', () async {
    await tokenStorage.saveTokens('test-user', _oldTokens);
    final releaseRefresh = Completer<void>();
    var refreshCalls = 0;
    final api = _FakeAuthApi((refreshToken) async {
      refreshCalls++;
      expect(refreshToken, _oldTokens.refreshToken);
      await releaseRefresh.future;
      return _newTokens;
    });
    final refresher = TokenRefresher(tokenStorage, api);

    final first = refresher.refreshToken('test-user');
    final second = refresher.refreshToken('test-user');
    releaseRefresh.complete();

    expect(await Future.wait([first, second]), [_newTokens, _newTokens]);
    expect(refreshCalls, 1);
    expect(await tokenStorage.getTokens('test-user'), _newTokens);
  });

  test('offline startup restores the cached session without refreshing',
      () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(_userSession, expiredTokens);
    var refreshCalls = 0;
    final authManager = createAuthManager(
      isOnline: false,
      startupTokenRefresher: TokenRefresher(
        tokenStorage,
        _FakeAuthApi((_) async {
          refreshCalls++;
          return _newTokens;
        }),
      ),
    );

    await authManager.initialize();

    expect(authManager.status, AuthStatus.authenticated);
    expect(appLocator.hasScope('test-user'), isTrue);
    expect(databaseFactory.openCalls, 1);
    expect(refreshCalls, 0);
    expect(preferences.getString(CacheKeys.activeUserKey), 'test-user');
    expect(await tokenStorage.getTokens('test-user'), expiredTokens);

    await authManager.logout();
  });

  test('a practice session from an earlier day ends at startup', () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await authStorage.persistAuthenticatedSession(
      _userSession.asPractice(yesterday),
      _loginTokens,
    );
    final authManager = createAuthManager(isOnline: false);

    await authManager.initialize();

    expect(authManager.status, AuthStatus.unauthenticated);
    expect(authManager.practiceDayEnded, isTrue);
    expect(databaseFactory.openCalls, 0);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user__practice'), isNull);
    expect(sessionStorage.readSession('test-user__practice')?.practice, isTrue,
        reason: 'practice data stays on the phone until Leave practice');
    expect(navigationService.routes, isEmpty,
        reason: 'startup shows the login screen by itself');
  });

  test(
      'leaving practice while a sync is in flight, then a practice login at '
      'once: the new practice database opens only after the old practice '
      'files are deleted', () async {
    final files = await Directory.systemTemp.createTemp('practice-files');
    addTearDown(() => files.delete(recursive: true));
    // The phone's files directory answers when the test says: the old
    // practice files are being deleted until then.
    final deletionMayGo = Completer<void>();
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (call) async {
      await deletionMayGo.future;
      return files.path;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
    final practiceFiles =
        Directory('${files.path}/user_data/test-user__practice');
    final databaseFactory = _TestDatabaseFactory();
    final filesAtOpen = <bool>[];
    databaseFactory.onOpen = (_) => filesAtOpen.add(practiceFiles.existsSync());
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final authManager = createAuthManager(authApi: _LoginAuthApi());
    await authManager.login(
        username: 'test-user', password: 'password', practice: true);
    await practiceFiles.create(recursive: true);

    // A sync's request in flight.
    final inFlight = Completer<void>();
    final sync = operationTracker.track(() => inFlight.future);
    final left = authManager.leavePractice();
    final again = authManager.login(
        username: 'test-user', password: 'password', practice: true);
    await Future<void>.delayed(Duration.zero);
    inFlight.complete();
    await sync;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    deletionMayGo.complete();
    await Future.wait([left, again]);

    expect(filesAtOpen, [false, false],
        reason: 'the second practice opens on no old files');
    expect(await practiceFiles.exists(), isFalse);
    expect(authManager.activeUserSession?.localId, 'test-user__practice');
  });

  test('a practice session ends when the app returns on a later day', () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final authManager = createAuthManager(authApi: _LoginAuthApi());
    await authManager.login(
      username: 'test-user',
      password: 'password',
      practice: true,
    );

    await authManager.endPracticeIfDayIsOver(DateTime.now());
    expect(authManager.status, AuthStatus.authenticated,
        reason: 'practice lasts the whole day it began');

    await authManager.endPracticeIfDayIsOver(
      DateTime.now().add(const Duration(days: 1)),
    );

    expect(authManager.status, AuthStatus.unauthenticated);
    expect(authManager.practiceDayEnded, isTrue);
    expect(navigationService.routes, [Routes.loginView]);
    expect(await tokenStorage.getTokens('test-user__practice'), isNull);
    await _waitFor(() => !appLocator.hasScope('test-user__practice'));
    expect(sessionStorage.readSession('test-user__practice')?.practice, isTrue,
        reason: 'practice data stays on the phone until Leave practice');

    await authManager.login(username: 'test-user', password: 'password');
    expect(authManager.practiceDayEnded, isFalse);
    expect(authManager.activeUserSession?.practice, isFalse);
    await authManager.logout();
  });

  test('ending a session leaves an open form to close its own objects',
      () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final authManager = createAuthManager(authApi: _LoginAuthApi());
    await authManager.login(
      username: 'test-user',
      password: 'password',
      practice: true,
    );
    await openFormScope('submission-1', (getIt) async {
      getIt.registerSingleton<FieldContextRegistry>(FieldContextRegistry());
    });
    final token = formScopeToken('submission-1');

    await authManager.endPracticeIfDayIsOver(
      DateTime.now().add(const Duration(days: 1)),
    );
    await _waitFor(() => !appLocator.hasScope('test-user__practice'));

    // The form screen is still on screen while the login screen slides in,
    // and rebuilds from its scope: it must still be there until the screen
    // goes and closes it (GlitchTip: FieldContextRegistry not registered).
    expect(appLocator.hasScope('submission-1'), isTrue);
    expect(appLocator.isRegistered<FieldContextRegistry>(), isTrue);

    await closeFormScope('submission-1', token: token);
    expect(appLocator.hasScope('submission-1'), isFalse);
  });

  test('opening a session queues uploads cut off by the app stopping',
      () async {
    final directory = await Directory.systemTemp.createTemp('requeue-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/test-user.db');
    final seed = AppDatabase(executor: NativeDatabase(file), userId: 'seed');
    await seed.into(seed.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: 'cut-off',
            formTemplate: 'form-1',
            templateVersion: 'form-1-v1',
            syncState: InstanceSyncStatus.uploading,
            isToUpdate: false,
          ),
        );
    await seed.close();
    appLocator.registerSingleton<DatabaseFactory>(_FileDatabaseFactory(file));
    await authStorage.persistAuthenticatedSession(_userSession, _loginTokens);
    final authManager = createAuthManager(isOnline: false);

    await authManager.initialize();

    final database = appLocator<AppDatabase>();
    expect(
      (await database.dataInstancesDao.getById('cut-off'))!.syncState,
      InstanceSyncStatus.finalized,
    );
    await authManager.logout();
  });

  test('every table screen of a session sends one upload at a time',
      () async {
    appLocator.registerSingleton<DatabaseFactory>(
      _TestDatabaseFactory(),
      dispose: (factory) => factory.close(),
    );
    await authStorage.persistAuthenticatedSession(_userSession, _loginTokens);
    final authManager = createAuthManager(isOnline: false);
    await authManager.initialize();
    final uploads = _HeldUploadClient();
    appLocator.registerSingleton<HttpClient<dynamic>>(uploads);
    final database = appLocator<AppDatabase>();
    await _insertSendable(database, ['first000001', 'second00001']);

    final first = appLocator<SubmissionTableService>().sync(['first000001']);
    await _waitFor(() => uploads.replies.length == 1);
    final second = appLocator<SubmissionTableService>().sync(['second00001']);
    for (var turn = 0; turn < 50; turn++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(uploads.replies, hasLength(1),
        reason: 'a send from another table screen waits for the first');

    uploads.replies[0].complete(_answer({
      'created': ['first000001'],
    }));
    await _waitFor(() => uploads.replies.length == 2);
    expect(
      (await database.dataInstancesDao.getById('first000001'))!.syncState,
      InstanceSyncStatus.synced,
    );
    uploads.replies[1].complete(_answer({
      'created': ['second00001'],
    }));
    await Future.wait([first, second]);
    await authManager.logout();
  });

  test('transient startup refresh failure restores the cached session',
      () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(_userSession, expiredTokens);
    var refreshCalls = 0;
    final authManager = createAuthManager(
      startupTokenRefresher: TokenRefresher(
        tokenStorage,
        _FakeAuthApi((_) {
          refreshCalls++;
          throw _refreshHttpError();
        }),
      ),
    );

    await authManager.initialize();

    expect(authManager.status, AuthStatus.authenticated);
    expect(appLocator.hasScope('test-user'), isTrue);
    expect(databaseFactory.openCalls, 1);
    expect(refreshCalls, 1);
    expect(preferences.getString(CacheKeys.activeUserKey), 'test-user');
    expect(await tokenStorage.getTokens('test-user'), expiredTokens);

    await authManager.logout();
  });

  test('rejected startup refresh clears credentials without navigating',
      () async {
    final databaseFactory = _TestDatabaseFactory();
    appLocator.registerSingleton<DatabaseFactory>(
      databaseFactory,
      dispose: (factory) => factory.close(),
    );
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(_userSession, expiredTokens);
    var refreshCalls = 0;
    final authManager = createAuthManager(
      startupTokenRefresher: TokenRefresher(
        tokenStorage,
        _FakeAuthApi((_) {
          refreshCalls++;
          throw _refreshHttpError(statusCode: 401);
        }),
      ),
    );

    await authManager.initialize();

    expect(authManager.status, AuthStatus.unauthenticated);
    expect(appLocator.hasScope('test-user'), isFalse);
    expect(databaseFactory.openCalls, 0);
    expect(refreshCalls, 1);
    expect(navigationService.routes, isEmpty);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test('expired authenticated request uses the persisted rotated access token',
      () async {
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    final rotatedTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().add(const Duration(hours: 1)),
      ),
      refreshToken: _newTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(
      _userSession,
      expiredTokens,
    );

    var refreshCalls = 0;
    final refresher = TokenRefresher(
      tokenStorage,
      _FakeAuthApi((refreshToken) async {
        refreshCalls++;
        expect(refreshToken, expiredTokens.refreshToken);
        return rotatedTokens;
      }),
    );
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..interceptors.add(
        AuthInterceptor(
          authStorage: authStorage,
          authManager: createAuthManager(),
          tokenRefresher: refresher,
        ),
      )
      ..httpClientAdapter = adapter;

    await dio.get<void>('/protected');

    expect(refreshCalls, 1);
    expect(
      adapter.lastRequest?.headers['Authorization'],
      'Bearer ${rotatedTokens.accessToken}',
    );
    expect(await tokenStorage.getTokens('test-user'), rotatedTokens);
  });

  test('failed request refresh clears credentials but keeps cached profile',
      () async {
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(
      _userSession,
      expiredTokens,
    );
    appLocator.pushNewScope(scopeName: 'test-user');

    final refresher = TokenRefresher(
      tokenStorage,
      _FakeAuthApi((_) => throw _refreshHttpError(statusCode: 401)),
    );
    final authManager = createAuthManager();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..interceptors.add(
        AuthInterceptor(
          authStorage: authStorage,
          authManager: authManager,
          tokenRefresher: refresher,
        ),
      )
      ..httpClientAdapter = _RecordingAdapter();

    var scopeWasOpenDuringFailureCleanup = false;
    await expectLater(
      operationTracker.track(() async {
        try {
          return await DefaultHttpAdapter(dio).request(
            resourceName: 'protected',
            path: '/protected',
            method: 'get',
          );
        } catch (_) {
          scopeWasOpenDuringFailureCleanup = appLocator.hasScope('test-user');
          rethrow;
        }
      }),
      throwsA(isA<RevokeTokenException>()),
    );
    await _waitFor(() => !appLocator.hasScope('test-user'));

    expect(scopeWasOpenDuringFailureCleanup, isTrue);
    expect(authManager.status, AuthStatus.unauthenticated);
    expect(navigationService.routes, [Routes.loginView]);
    expect(preferences.getString(CacheKeys.activeUserKey), isNull);
    expect(await tokenStorage.getTokens('test-user'), isNull);
    expect(sessionStorage.readSession('test-user')?.id, _userSession.id);
  });

  test('transient request refresh failure preserves the active session',
      () async {
    final expiredTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(
      _userSession,
      expiredTokens,
    );
    appLocator.pushNewScope(scopeName: 'test-user');

    final refresher = TokenRefresher(
      tokenStorage,
      _FakeAuthApi((_) => throw _refreshHttpError()),
    );
    final authManager = createAuthManager();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..interceptors.add(
        AuthInterceptor(
          authStorage: authStorage,
          authManager: authManager,
          tokenRefresher: refresher,
        ),
      )
      ..httpClientAdapter = _RecordingAdapter();

    await expectLater(
      operationTracker.track(
        () => DefaultHttpAdapter(dio).request(
          resourceName: 'protected',
          path: '/protected',
          method: 'get',
        ),
      ),
      throwsA(isA<NetworkHttpError>()),
    );

    expect(appLocator.hasScope('test-user'), isTrue);
    expect(navigationService.routes, isEmpty);
    expect(preferences.getString(CacheKeys.activeUserKey), 'test-user');
    expect(await tokenStorage.getTokens('test-user'), expiredTokens);
  });

  test('a repeated 401 with a valid token expires the session', () async {
    final validTokens = (
      accessToken: _jwtExpiringAt(
        DateTime.now().add(const Duration(hours: 1)),
      ),
      refreshToken: _oldTokens.refreshToken,
    );
    await authStorage.persistAuthenticatedSession(_userSession, validTokens);
    appLocator.pushNewScope(scopeName: 'test-user');
    final authManager = createAuthManager();
    final adapter = _UnauthorizedAdapter();
    final interceptor = AuthInterceptor(
      authStorage: authStorage,
      authManager: authManager,
      tokenRefresher: TokenRefresher(
        tokenStorage,
        _FakeAuthApi((_) async => _newTokens),
      ),
    );
    interceptor.retryClient.httpClientAdapter = adapter;
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..interceptors.add(interceptor)
      ..httpClientAdapter = adapter;

    await expectLater(
      operationTracker.track(
        () => DefaultHttpAdapter(dio).request(
          resourceName: 'protected',
          path: '/protected',
          method: 'get',
        ),
      ),
      throwsA(isA<RevokeTokenException>()),
    );
    await _waitFor(() => !appLocator.hasScope('test-user'));

    expect(adapter.requestCount, 2);
    expect(authManager.status, AuthStatus.unauthenticated);
    expect(navigationService.routes, [Routes.loginView]);
    expect(await tokenStorage.getTokens('test-user'), isNull);
  });

  test('concurrent session expiration drains operations and navigates once',
      () async {
    await authStorage.persistAuthenticatedSession(_userSession, _oldTokens);
    appLocator.pushNewScope(scopeName: 'test-user');
    final authManager = createAuthManager();
    final releaseOperation = Completer<void>();
    final operation = operationTracker.track(() => releaseOperation.future);

    await Future.wait([
      authManager.expireSession(),
      authManager.expireSession(),
    ]);

    expect(authManager.status, AuthStatus.unauthenticated);
    expect(navigationService.routes, [Routes.loginView]);
    expect(appLocator.hasScope('test-user'), isTrue);

    releaseOperation.complete();
    await operation;
    await _waitFor(() => !appLocator.hasScope('test-user'));

    expect(appLocator.hasScope('test-user'), isFalse);
  });
}

const _oldTokens = (
  accessToken: 'old-access-token',
  refreshToken: 'old-refresh-token',
);
const _newTokens = (
  accessToken: 'new-access-token',
  refreshToken: 'new-refresh-token',
);
const _loginTokens = (
  accessToken: 'login-access-token',
  refreshToken: 'login-refresh-token',
);

const _userSession = UserSession(
  id: 'user-id',
  username: 'test-user',
  activated: true,
  authorities: [],
  activityUIDs: [],
  userTeamsUIDs: [],
  managedTeamsUIDs: [],
  userGroupsUIDs: [],
  userFormsUIDs: [],
);

String _jwtExpiringAt(DateTime expiration) {
  String encode(Map<String, Object> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  final header = encode({'alg': 'none', 'typ': 'JWT'});
  final payload = encode({
    'exp': expiration.millisecondsSinceEpoch ~/ 1000,
  });
  return '$header.$payload.signature';
}

NetworkHttpError _refreshHttpError({int? statusCode}) {
  final request = RequestOptions(path: '/api/v1/refresh');
  final response = statusCode == null
      ? null
      : Response<void>(
          requestOptions: request,
          statusCode: statusCode,
          statusMessage: statusCode == 401 ? 'Unauthorized' : 'Error',
        );
  return NetworkHttpError.fromDioException(
    DioException(
      requestOptions: request,
      response: response,
      type: response == null
          ? DioExceptionType.connectionError
          : DioExceptionType.badResponse,
      error: response == null ? StateError('offline') : null,
    ),
  );
}

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi(this._refresh);

  final Future<TokenPair> Function(String refreshToken) _refresh;

  @override
  Future<TokenPair> refreshToken(String refreshToken) => _refresh(refreshToken);
}

class _LoginAuthApi extends AuthApi {
  @override
  Future<AuthResponse> login(username, password) async => AuthResponse(
        accessToken: _loginTokens.accessToken,
        refreshToken: _loginTokens.refreshToken,
      );

  @override
  Future<UserSession> getUserProfile(String accessToken) async => _userSession;
}

class _FakeConnectivityService implements ConnectivityService {
  _FakeConnectivityService(this.online);

  final bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryStorageService implements StorageService {
  final Map<String, String> values = {};
  String? failWriteKey;

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    values.clear();
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<Map<String, String?>> readAll() async => Map.of(values);

  @override
  Future<void> write(String key, String value) async {
    if (key == failWriteKey) {
      throw StateError('Secure storage write failed: $key');
    }
    values[key] = value;
  }
}

class _FileDatabaseFactory extends DatabaseFactory {
  _FileDatabaseFactory(this.file);

  final File file;
  QueryExecutor? _executor;

  @override
  Future<QueryExecutor> openForUser(String userId) async =>
      _executor = NativeDatabase(file);

  @override
  Future<void> closeForUser(String userId) => close();

  @override
  Future<void> close() async {
    await _executor?.close();
    _executor = null;
  }
}

class _TestDatabaseFactory extends DatabaseFactory {
  _TestDatabaseFactory({this.failOpen = false});

  final bool failOpen;
  final _executors = <QueryExecutor>[];
  var openCalls = 0;
  var closeForUserCalls = 0;

  /// Told of each database the app opens, as it opens.
  void Function(String userId)? onOpen;

  @override
  Future<QueryExecutor> openForUser(String userId) async {
    openCalls++;
    onOpen?.call(userId);
    if (failOpen) {
      throw StateError('Database open failed: $userId');
    }
    final executor = NativeDatabase.memory();
    _executors.add(executor);
    return executor;
  }

  @override
  Future<void> closeForUser(String userId) async {
    closeForUserCalls++;
    await close();
  }

  @override
  Future<void> close() async {
    for (final executor in _executors) {
      await executor.close();
    }
    _executors.clear();
  }
}

class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _UnauthorizedAdapter implements HttpClientAdapter {
  var requestCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    return ResponseBody.fromString(
      '{}',
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _RecordingNavigationService extends NavigationService {
  final routes = <String>[];

  @override
  Future<T?>? clearStackAndShow<T>(
    String routeName, {
    dynamic arguments,
    int? id,
    Map<String, String>? parameters,
  }) {
    routes.add(routeName);
    return Future<T?>.value();
  }
}

Future<void> _waitFor(bool Function() condition) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('Condition did not become true');
}

Future<void> _insertSendable(AppDatabase database, List<String> ids) async {
  await database.customStatement('''
    INSERT INTO form_templates (id, version_uid, version_number, name)
    VALUES ('form-1', 'version-1', 1, 'Session upload form');
  ''');
  await database.into(database.formTemplateVersions).insert(
        FormTemplateVersion(
          id: 'version-1',
          template: 'form-1',
          versionNumber: 1,
          fields: [
            FieldTemplate(id: 'text', name: 'textField', type: ValueType.Text),
          ],
          sections: const [],
          options: const [],
        ),
      );
  for (final id in ids) {
    await database.into(database.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            syncState: InstanceSyncStatus.finalized,
            isToUpdate: false,
            formData: const Value({'textField': 'value'}),
          ),
        );
  }
}

Response<dynamic> _answer(Map<String, dynamic> summary) => Response<dynamic>(
      data: summary,
      requestOptions: RequestOptions(path: 'dataSubmission/bulk'),
    );

/// Holds every upload request until the test answers it.
class _HeldUploadClient extends HttpClient<dynamic> {
  final List<Completer<Response<dynamic>>> replies = [];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) {
    final reply = Completer<Response<dynamic>>();
    replies.add(reply);
    return reply.future;
  }
}
