import 'dart:convert';
import 'dart:typed_data';

import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/core/auth/auth_api.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the login screen says for each way the server refuses a login at
/// `POST /api/v1/authenticate`. The answers are the ones data-run-api's
/// `ExceptionTranslator` gives under its production profile: a login that
/// breaks `LoginVM`'s rules (username 1 to 50 characters, password 4 to
/// 100) is refused with 400 before any account is looked at; a wrong
/// username or password with 401.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => S.load(const Locale('ar')));

  const wrongLogin = 'اسم المستخدم أو كلمة المرور غير صحيحة. حاول مرة أخرى.';
  const notCompleted =
      'تعذّر إكمال العملية. حاول مرة أخرى، وإن تكرر، فأبلغ مسؤول النظام.';

  final refusals = <({
    String what,
    String username,
    String password,
    int status,
    Map<String, Object?> answer,
    String shown,
  })>[
    (
      what: 'a password of 3 characters (400)',
      username: 'team7',
      password: 'abc',
      status: 400,
      answer: _brokenLoginRule('password', 'size must be between 4 and 100'),
      shown: wrongLogin,
    ),
    (
      what: 'a password of 1 character (400)',
      username: 'team7',
      password: 'a',
      status: 400,
      answer: _brokenLoginRule('password', 'size must be between 4 and 100'),
      shown: wrongLogin,
    ),
    (
      what: 'a username of 51 characters (400)',
      username: 'u' * 51,
      password: 'secret',
      status: 400,
      answer: _brokenLoginRule('username', 'size must be between 1 and 50'),
      shown: wrongLogin,
    ),
    (
      what: 'a wrong password (401)',
      username: 'team7',
      password: 'secret',
      status: 401,
      answer: _wrongCredentials,
      shown: wrongLogin,
    ),
    (
      what: 'a server fault (500)',
      username: 'team7',
      password: 'secret',
      status: 500,
      answer: _serverFault,
      shown: notCompleted,
    ),
  ];

  for (final refusal in refusals) {
    test('the login screen\'s message for ${refusal.what}', () async {
      final server = _Server(refusal.status, refusal.answer);
      final api = AuthApi(transport: server);

      final error = await api
          .login(refusal.username, refusal.password)
          .then<Object?>((_) => null, onError: (Object error) => error);

      expect(server.requests.single.method, 'POST');
      expect(server.requests.single.path, '/api/v1/authenticate');
      expect(server.requests.single.data, {
        'username': refusal.username,
        'password': refusal.password,
      });
      expect(error, isNotNull, reason: 'the login must fail');
      expect(ErrorMessage.getMessage(error), refusal.shown);
    });
  }
}

/// A login body that breaks one of `LoginVM`'s rules on [field].
Map<String, Object?> _brokenLoginRule(String field, String rule) => {
      'type': 'https://datarun.nmcpye.org/problem/constraint-violation',
      'title': 'Method argument not valid',
      'status': 400,
      'detail': 'Unexpected runtime exception',
      'instance': '/api/v1/authenticate',
      'message': 'error.validation',
      'path': '/api/v1/authenticate',
      'fieldErrors': [
        {'objectName': 'loginVM', 'field': field, 'message': rule},
      ],
    };

const _wrongCredentials = <String, Object?>{
  'type': 'https://datarun.nmcpye.org/problem/problem-with-message',
  'title': 'Unauthorized',
  'status': 401,
  'detail': 'Bad credentials',
  'instance': '/api/v1/authenticate',
  'message': 'error.http.401',
  'path': '/api/v1/authenticate',
};

const _serverFault = <String, Object?>{
  'type': 'https://datarun.nmcpye.org/problem/problem-with-message',
  'title': 'Internal Server Error',
  'status': 500,
  'detail': 'Failure during data access',
  'instance': '/api/v1/authenticate',
  'message': 'error.http.500',
  'path': '/api/v1/authenticate',
};

/// Answers every request with [status] and [answer], and keeps the
/// requests it was sent.
class _Server implements HttpClientAdapter {
  _Server(this.status, this.answer);

  final int status;
  final Map<String, Object?> answer;
  final requests = <RequestOptions>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(answer),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}
