import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/session_readers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'route_harness.dart';

/// `GET myDetails` (MyDetailsReader), `POST authenticate` and `POST
/// refresh` (SessionTokensReader), on their sample answers.
void main() {
  group('myDetails', () {
    test('reads the uid, username, first name, mobile and own teams', () {
      final log = ReadLog();
      final session = MyDetailsReader.read(sampleAnswer('myDetails'), log);

      expect(session.id, 'Usr0000001a');
      expect(session.username, 'field-user');
      expect(session.firstName, 'Field');
      expect(session.mobile, '700000001');
      expect(session.userTeamsUIDs, ['Tm00000001a']);
      expect(log.isEmpty, isTrue);
    });

    test('an unknown key, and authorities in another shape, are not read', () {
      final answer = sampleAnswer('myDetails')
        ..['preferences'] = {'theme': 'dark'}
        ..['authorities'] = ['ROLE_USER', 'ROLE_SUPERVISOR'];

      final session = MyDetailsReader.read(answer, ReadLog());

      expect(session.username, 'field-user');
    });

    test('missing optional fields are tolerated', () {
      final answer = sampleAnswer('myDetails')
        ..remove('firstName')
        ..remove('mobile')
        ..remove('userTeamsUIDs')
        ..remove('activated');

      final session = MyDetailsReader.read(answer, ReadLog());

      expect(session.firstName, isNull);
      expect(session.userTeamsUIDs, isEmpty);
    });

    test('a value of another type is left out and reported', () {
      final log = ReadLog();
      final answer = sampleAnswer('myDetails')
        ..['mobile'] = 700000001
        ..['userTeamsUIDs'] = ['Tm00000001a', 12];

      final session = MyDetailsReader.read(answer, log);

      expect(session.mobile, isNull);
      expect(session.userTeamsUIDs, ['Tm00000001a']);
      expect(log.droppedValues, 2);
    });

    test('a profile without its username fails the login', () {
      expect(
        () => MyDetailsReader.read(
            sampleAnswer('myDetails')..remove('username'), ReadLog()),
        throwsFormatException,
      );
    });
  });

  group('authenticate and refresh', () {
    test('read both tokens; an unknown key is ignored', () {
      for (final name in ['authenticate', 'refresh']) {
        final answer = sampleAnswer(name)
          ..['idToken'] = 'x'
          ..['expiresIn'] = 864000;

        final tokens = SessionTokensReader.read(answer);

        expect(tokens.accessToken, startsWith('eyJ'));
        expect(tokens.refreshToken, hasLength(36));
      }
    });

    test('an answer without its refresh token fails, as a format error', () {
      expect(
        () => SessionTokensReader.read(
            sampleAnswer('refresh')..remove('refreshToken')),
        throwsFormatException,
      );
    });
  });
}
