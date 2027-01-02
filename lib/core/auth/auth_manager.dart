import 'dart:async';

import 'package:datarunmobile/core/auth/auth_failure_policy.dart';
import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/util/user_file_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/db_factory/database_factory.dart';
import 'package:datarunmobile/di/app_environment.dart';
import 'package:datarunmobile/di/init_active_session_scope.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_service.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/auth/auth_api.dart';
import 'package:datarunmobile/core/auth/auth_storage.dart';
import 'package:datarunmobile/core/auth/token_refresher.dart';
import 'package:datarunmobile/core/auth/token_string_extension.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:datarunmobile/core/telemetry/app_telemetry.dart';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:stacked_services/stacked_services.dart';

enum AuthStatus {
  unknown, // Initial state, checking authentication
  unauthenticated,
  authenticated,
}

/// A service to manage user authentication and session-specific dependencies.
@lazySingleton
class AuthManager extends ChangeNotifier {
  AuthManager({
    required AuthStorage authStorage,
    required AuthApi authApi,
    required TokenRefresher tokenRefresher,
    required ConnectivityService connectivityService,
    required SessionOperationTracker sessionOperationTracker,
  })  : _authStorage = authStorage,
        _authApi = authApi,
        _tokenRefresher = tokenRefresher,
        _connectivityService = connectivityService,
        _sessionOperationTracker = sessionOperationTracker;

  final AuthStorage _authStorage;
  final TokenRefresher _tokenRefresher;
  final ConnectivityService _connectivityService;
  final SessionOperationTracker _sessionOperationTracker;
  AuthStatus _status = AuthStatus.unknown;
  Future<void>? _sessionEnd;
  Future<void>? _scopeClosure;
  String? _sessionScopeUserId;
  bool _practiceDayEnded = false;

  /// The full User object for the active user
  UserSession? _activeUserSession;

  final AuthApi _authApi;

  String get apiBaseUrl => AppEnvironment.apiBaseUrl;

  AuthStatus get status => _status;

  String? get activeUserId => _activeUserSession?.localId;

  UserSession? get activeUserSession => _activeUserSession;

  /// Whether the last session was a practice session ended because its day
  /// was over; the login screen says so until the next login.
  bool get practiceDayEnded => _practiceDayEnded;

  /// Checks for any active session or previously logged in users.
  Future<void> initialize() async {
    _status = AuthStatus.unknown;
    notifyListeners();

    try {
      if (_storedPracticeDayIsOver()) {
        await _endPracticeDay(navigateToLogin: false);
        return;
      }
      final userSession = await _loadStartupSession();
      await _restoreSession(userSession);
      try {
        await AppTelemetry.setUser(activeUserSession);
      } catch (error, stackTrace) {
        logError(
          'Failed to restore authenticated telemetry identity',
          source: error,
          stackTrace: stackTrace,
        );
      }
    } catch (error) {
      if (isCredentialRejection(error)) {
        await _beginSessionEnd(navigateToLogin: false);
      } else {
        _status = AuthStatus.unauthenticated;
        _activeUserSession = null;
        await AppTelemetry.setUser(null);
      }
    } finally {
      notifyListeners();
    }
  }

  bool _storedPracticeDayIsOver() {
    try {
      return _authStorage.getActiveSession().practiceDayIsOver(DateTime.now());
    } catch (_) {
      return false; // no stored session: the normal startup path decides
    }
  }

  /// Ends the active practice session once its day is over (see
  /// [UserSession.practiceDayIsOver]); the next login is a real one unless
  /// Practice is switched on again. The app calls this when it returns to the
  /// foreground, and [initialize] does the same at startup. The practice data
  /// stays on the phone: only [leavePractice] deletes it.
  Future<void> endPracticeIfDayIsOver([DateTime? now]) async {
    final session = _activeUserSession;
    if (session == null || !session.practiceDayIsOver(now ?? DateTime.now())) {
      return;
    }
    await _endPracticeDay(navigateToLogin: true);
  }

  Future<void> _endPracticeDay({required bool navigateToLogin}) {
    logInfo('Practice session ended: its day is over');
    _practiceDayEnded = true;
    return _beginSessionEnd(navigateToLogin: navigateToLogin);
  }

  Future<UserSession> _loadStartupSession() async {
    final userId = _authStorage.getActiveUserId();
    final tokenPair = await _authStorage.getActiveUserToken();
    final userSession = _authStorage.getActiveSession();
    if (tokenPair.accessToken.isAccessTokenValid) {
      return userSession;
    }

    bool isOnline;
    try {
      isOnline = await _connectivityService.isOnline;
    } catch (_) {
      return userSession;
    }
    if (!isOnline) return userSession;

    try {
      await _tokenRefresher.refreshToken(userId);
    } catch (error) {
      if (isCredentialRejection(error)) rethrow;
      if (error is NetworkHttpError) return userSession;
      rethrow;
    }

    return userSession;
  }

  bool isAuthenticated() {
    return _status == AuthStatus.authenticated;
  }

  /// user login.
  /// On successful login, it creates a new GetIt scope for the user session.
  /// With [practice], the session is a practice session: its uploads are
  /// checked by the server but never stored, and its data on the phone is
  /// kept apart from the real session of the same account.
  Future<UserSession> login({
    required String username,
    required String password,
    bool practice = false,
  }) async {
    _status = AuthStatus.unknown;
    notifyListeners();
    var credentialsPersisted = false;
    var operationTrackingResumed = false;
    String? sessionUserId;

    try {
      final authResponse = await _authApi.login(username, password);
      final profile = await _authApi.getUserProfile(authResponse.accessToken);
      final userSession = practice ? profile.asPractice() : profile;
      sessionUserId = userSession.localId;

      // A session that is ending: its end, then its scope's closure (the
      // practice files' deletion included) come before this session opens.
      final sessionEnd = _sessionEnd;
      if (sessionEnd != null) {
        await sessionEnd.catchError((Object _) {});
      }
      final scopeClosure = _scopeClosure;
      if (scopeClosure != null) {
        await scopeClosure;
      }

      await _authStorage.persistAuthenticatedSession(userSession, (
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken
      ));
      credentialsPersisted = true;

      _sessionEnd = null;
      _sessionOperationTracker.resume();
      operationTrackingResumed = true;
      await _activateUserSession(userSession);
      _practiceDayEnded = false;

      try {
        await AppTelemetry.setUser(userSession);
      } catch (error, stackTrace) {
        logError(
          'Failed to set authenticated telemetry identity',
          source: error,
          stackTrace: stackTrace,
        );
      }

      return userSession;
    } catch (error, s) {
      logError('Login failed', source: error, stackTrace: s);
      if (operationTrackingResumed) {
        await _sessionOperationTracker.stopAndWaitForIdle();
      }
      if (credentialsPersisted) {
        try {
          await _authStorage.clearActiveUser();
        } catch (cleanupError, cleanupStackTrace) {
          logError(
            'Failed to roll back login credentials',
            source: cleanupError,
            stackTrace: cleanupStackTrace,
          );
        }
      }
      if (sessionUserId != null) {
        try {
          await _closeFailedLoginScope(sessionUserId);
        } catch (cleanupError, cleanupStackTrace) {
          logError(
            'Failed to roll back login scope',
            source: cleanupError,
            stackTrace: cleanupStackTrace,
          );
        }
      }
      _status = AuthStatus.unauthenticated;
      _activeUserSession = null;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> _closeFailedLoginScope(String userId) async {
    if (appLocator.hasScope(userId)) {
      // Only the user's scope. An open form's scope above it belongs to its
      // screen, which is still on screen while the login screen slides in and
      // closes that scope when it goes (form_scope.dart); dropping it here
      // made that screen's last frames fail.
      await appLocator.dropScope(userId);
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = false;
    }
    if (_sessionScopeUserId == userId) {
      _sessionScopeUserId = null;
    }
  }

  /// Restores a session from previously stored tokens.
  Future<void> _restoreSession(UserSession userSession) async {
    await _authStorage.getActiveUserToken();
    await _activateUserSession(userSession);
  }

  /// Activates a user session after login or restoration.
  /// This is the core logic for switching between users.
  Future<void> _activateUserSession(UserSession userSession) async {
    WidgetsFlutterBinding.ensureInitialized();
    final sessionUserId = userSession.localId;
    final previousScopeUserId = _sessionScopeUserId;
    if (previousScopeUserId != null &&
        appLocator.hasScope(previousScopeUserId)) {
      await appLocator.popScopesTill(previousScopeUserId);
      logDebug('Previous user session scope popped: $previousScopeUserId');
    } else if (appLocator.hasScope(sessionUserId)) {
      await appLocator.popScopesTill(sessionUserId);
      logDebug('Previous user session scope popped: $sessionUserId');
    }

    await appLocator.pushNewScopeAsync(
      scopeName: sessionUserId,
      init: (getIt) async {
        getIt.enableRegisteringMultipleInstancesOfOneType();
        final databaseFactory = appLocator<DatabaseFactory>();
        final executor = await databaseFactory.openForUser(sessionUserId);
        try {
          final database =
              AppDatabase(executor: executor, userId: sessionUserId);
          await _requeueInterruptedUploads(database);
          getIt.registerSingleton<AppDatabase>(
            database,
            dispose: (db) async {
              logDebug('AppDatabase dispose');
              await db.close();
              await databaseFactory.closeForUser(db.userId);
            },
          );
          getIt.registerSingleton<UserSession>(
            userSession,
            instanceName: 'activeUser',
          );
          // One upload service per session: every table screen of the
          // session sends through it.
          getIt.registerLazySingleton<SubmissionUploadService>(
            () => SubmissionUploadService(
              database: database,
              apiClient: getIt<HttpClient<dynamic>>(),
              operationTracker: _sessionOperationTracker,
              practice: userSession.practice,
            ),
          );
          getIt.registerFactory<SubmissionTableService>(
            () => SubmissionTableService(
              database: database,
              uploadService: getIt<SubmissionUploadService>(),
            ),
          );
        } catch (_) {
          await databaseFactory.closeForUser(sessionUserId);
          rethrow;
        }
      },
    );

    registerUserConfigurationDatasources(appLocator);
    registerSessionSync(
      appLocator,
      operationTracker: _sessionOperationTracker,
    );

    logDebug('New user session scope pushed: ${sessionUserId}');

    _sessionScopeUserId = sessionUserId;
    _activeUserSession = userSession;
    _status = AuthStatus.authenticated;
  }

  /// No upload is in flight while a session opens (a previous session's
  /// operations finish before its scope closes), so a submission still marked
  /// as uploading was cut off when the app last stopped; queue it again.
  Future<void> _requeueInterruptedUploads(AppDatabase database) async {
    try {
      final requeued =
          await database.dataInstancesDao.requeueInterruptedUploads();
      if (requeued > 0) {
        logInfo('Queued $requeued interrupted uploads to be sent again');
      }
    } catch (error, stackTrace) {
      logError(
        'Failed to queue interrupted uploads again',
        source: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Logs out the currently active user.
  Future<void> logout() async {
    await _beginSessionEnd();
    await _scopeClosure;
  }

  /// How long [leavePractice] waits for the practice files to go.
  static const practiceFilesWait = Duration(seconds: 10);

  /// Ends a practice session and deletes everything it stored on the phone.
  /// The real session of the same account is untouched.
  ///
  /// The files go once the session's operations have ended (a sync's
  /// request in flight is cancelled at once) and its database has closed,
  /// as part of the session's closing, which the next login waits for: a
  /// practice login at once never opens a database whose files are then
  /// deleted. This waits for that at most [practiceFilesWait]; the files
  /// still go after it.
  Future<void> leavePractice() async {
    final session = _activeUserSession;
    if (session == null || !session.practice) return;
    await _beginSessionEnd(deleteFilesOf: session.localId);
    await _scopeClosure?.timeout(practiceFilesWait, onTimeout: () {
      logInfo('The practice files are still being deleted');
    });
  }

  /// Invalidates a rejected session without blocking the request that detected
  /// it. The user scope closes after active sync/upload cleanup has completed.
  Future<void> expireSession() => _beginSessionEnd();

  /// Ends the session, once. With [deleteFilesOf], its closing deletes
  /// that session's files once its database has closed.
  Future<void> _beginSessionEnd({
    bool navigateToLogin = true,
    String? deleteFilesOf,
  }) {
    final currentEnd = _sessionEnd;
    if (currentEnd != null) return currentEnd;

    final completion = Completer<void>();
    _sessionEnd = completion.future;
    unawaited(_performSessionEnd(
      navigateToLogin: navigateToLogin,
      deleteFilesOf: deleteFilesOf,
    ).then(
      (_) => completion.complete(),
      onError: (Object error, StackTrace stackTrace) {
        completion.completeError(error, stackTrace);
      },
    ));
    return completion.future;
  }

  Future<void> _performSessionEnd({
    required bool navigateToLogin,
    String? deleteFilesOf,
  }) async {
    final userId = _sessionScopeUserId ?? _activeUserIdFromStorage();
    final idle = _sessionOperationTracker.stopAndWaitForIdle();

    _status = AuthStatus.unknown;
    notifyListeners();

    _activeUserSession = null;
    _status = AuthStatus.unauthenticated;

    try {
      await _authStorage.clearActiveUser();
    } catch (error, stackTrace) {
      logError(
        'Failed to clear ended session credentials',
        source: error,
        stackTrace: stackTrace,
      );
    }

    try {
      await AppTelemetry.setUser(null);
    } catch (error, stackTrace) {
      logError(
        'Failed to clear ended session telemetry identity',
        source: error,
        stackTrace: stackTrace,
      );
    }

    if (navigateToLogin) {
      try {
        appLocator<NavigationService>().clearStackAndShow(Routes.loginView);
      } catch (error, stackTrace) {
        logError(
          'Failed to show login after session ended',
          source: error,
          stackTrace: stackTrace,
        );
      }
    }
    notifyListeners();

    _scopeClosure =
        _closeScopeWhenIdle(userId, idle, deleteFilesOf: deleteFilesOf);
    unawaited(_scopeClosure!.catchError((Object error, StackTrace stackTrace) {
      logError(
        'Failed to close ended user scope',
        source: error,
        stackTrace: stackTrace,
      );
    }));
  }

  String? _activeUserIdFromStorage() {
    try {
      return _authStorage.getActiveUserId();
    } catch (_) {
      return null;
    }
  }

  Future<void> _closeScopeWhenIdle(
    String? userId,
    Future<void> idle, {
    String? deleteFilesOf,
  }) async {
    await idle;
    if (userId != null) {
      if (appLocator.hasScope(userId)) {
        // Only the user's scope. An open form's scope above it belongs to
        // its screen, which is still on screen while the login screen
        // slides in and closes that scope when it goes (form_scope.dart);
        // dropping it here made that screen's last frames fail.
        await appLocator.dropScope(userId);
        driftRuntimeOptions.dontWarnAboutMultipleDatabases = false;
        logDebug('Ended user session scope popped: $userId');
      }
      if (_sessionScopeUserId == userId) {
        _sessionScopeUserId = null;
      }
    }
    // Its database is closed now.
    if (deleteFilesOf != null) {
      try {
        await UserFileManager(deleteFilesOf).deleteUserFiles();
      } catch (error, stackTrace) {
        logError(
          'Failed to delete practice data',
          source: error,
          stackTrace: stackTrace,
        );
      }
    }
  }
}
