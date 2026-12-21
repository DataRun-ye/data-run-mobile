import 'package:datarunmobile/core/auth/auth_response.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET myDetails`: the signed-in user's profile (server
/// `CurrentUserProfileV1`), read once at login.
///
/// Read: `id` (the user's uid: crash reports name the user by it) and
/// `username` (keys the phone's database and session), both required: an
/// answer without them fails the login, as before; `firstName` (the
/// drawer, settings, crash reports), `mobile` (settings) and
/// `userTeamsUIDs` (the drawer's own teams: its text values).
///
/// Not read: `lastName`, `email`, `langKey`, `activated`, `imageUrl`,
/// `authorities` (whose shape the old reader cast strictly), the counts,
/// `activityUIDs`, `managedTeamsUIDs`, `userGroupsUIDs`, `userFormsUIDs`:
/// no feature reads them.
abstract final class MyDetailsReader {
  static const route = 'myDetails';

  static UserSession read(Object? answer, ReadLog log) {
    if (answer is! Map) {
      throw FormatException('The profile is ${describeValue(answer)}');
    }
    final row = RowReader(route, answer, log,
        id: answer['id'] is String ? answer['id'] as String : null);
    try {
      return UserSession(
        id: row.text('id'),
        username: row.text('username'),
        firstName: row.optionalText('firstName'),
        mobile: row.optionalText('mobile'),
        userTeamsUIDs: _texts(row, 'userTeamsUIDs'),
        activated: true,
        authorities: const [],
        activityUIDs: const [],
        managedTeamsUIDs: const [],
        userGroupsUIDs: const [],
        userFormsUIDs: const [],
      );
    } on SkippedRow catch (skipped) {
      throw FormatException('The profile has ${skipped.reason}');
    }
  }

  static List<String> _texts(RowReader row, String key) {
    final values = row.optionalList(key) ?? const [];
    final texts = values.whereType<String>().toList();
    if (texts.length < values.length) {
      row.log.droppedValue(route,
          id: row.id,
          field: key,
          what: '${values.length - texts.length} not text');
    }
    return texts;
  }
}

/// `POST authenticate` and `POST refresh`: the session's tokens (server
/// `TokenRefreshResponse`).
///
/// Read: `accessToken` and `refreshToken`, both required: an answer
/// without them fails the login or the refresh, as before. Not read:
/// anything else the server adds (an id token, an expiry); the
/// `Authorization` header authenticate also sends.
abstract final class SessionTokensReader {
  static AuthResponse read(Object? answer) {
    if (answer is! Map) {
      throw FormatException('The token answer is ${describeValue(answer)}');
    }
    final row = RowReader('tokens', answer, ReadLog());
    try {
      return AuthResponse(
        accessToken: row.text('accessToken'),
        refreshToken: row.text('refreshToken'),
      );
    } on SkippedRow catch (skipped) {
      throw FormatException('The token answer has ${skipped.reason}');
    }
  }
}
