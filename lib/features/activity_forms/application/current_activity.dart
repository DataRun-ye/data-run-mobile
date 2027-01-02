import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/shared/activity_model.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The activity the home last showed, kept per user
/// ([UserSession.localId]), so the app opens on it again.
@injectable
class CurrentActivityStore {
  CurrentActivityStore(this._prefs) : _activeSession = _currentSession;

  /// For tests: reads the active session from [activeSession].
  CurrentActivityStore.forSession(this._prefs, this._activeSession);

  /// Keyed by this name, ':' and the session's [UserSession.localId].
  static const String key = 'home_activity';

  final SharedPreferences _prefs;
  final UserSession? Function() _activeSession;

  static UserSession? _currentSession() =>
      appLocator.isRegistered<AuthManager>()
          ? appLocator<AuthManager>().activeUserSession
          : null;

  String? get kept {
    final session = _activeSession();
    return session == null ? null : _prefs.getString('$key:${session.localId}');
  }

  Future<void> keep(String activityId) async {
    final session = _activeSession();
    if (session == null) return;
    await _prefs.setString('$key:${session.localId}', activityId);
  }

  /// The activity the home shows among the [enabled] ones: the one kept
  /// while it is enabled; else the first. Null when none is enabled.
  ActivityModel? pick(List<ActivityModel> enabled) {
    final kept = this.kept;
    return enabled.where((a) => a.id == kept).firstOrNull ??
        enabled.firstOrNull;
  }
}
