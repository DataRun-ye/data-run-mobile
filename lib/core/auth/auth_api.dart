import 'package:datarunmobile/core/auth/auth_response.dart';
import 'package:datarunmobile/core/exception/authentication_exception.dart';
import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/exception/d_exception.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/app_version_interceptor.dart';
import 'package:datarunmobile/core/http/server_clock.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/session_readers.dart';
import 'package:datarunmobile/di/app_environment.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

@injectable
class AuthApi {
  /// [transport] answers in the network's place, in tests.
  AuthApi({@ignoreParam HttpClientAdapter? transport})
      : _dioClient = Dio()
          ..options.baseUrl = AppEnvironment.apiBaseUrl
          ..options.headers = {
            'content-type': 'application/json; charset=utf-8'
          }
          ..options.connectTimeout = const Duration(seconds: 20)
          ..options.receiveTimeout = const Duration(seconds: 30)
          ..interceptors.add(AppVersionInterceptor())
          ..interceptors.add(ServerClockInterceptor()) {
    if (transport != null) _dioClient.httpClientAdapter = transport;
  }

  final Dio _dioClient;

  String get apiPath => AppEnvironment.apiV1Path;

  Future<AuthResponse> login(username, password) async {
    try {
      final response = await _dioClient.post('$apiPath/authenticate',
          data: {'username': username, 'password': password},
          options: Options(
            extra: {'skipAuth': true},
            receiveTimeout: const Duration(seconds: 70),
            sendTimeout: const Duration(seconds: 40),
          ));

      return SessionTokensReader.read(response.data);
    } on DioException catch (e, s) {
      logError('Error during login', source: e, stackTrace: s);
      // The server refuses a wrong username or password with 401, and a
      // login outside its rules for one (data-run-api's LoginVM: username
      // 1 to 50 characters, password 4 to 100) with 400 before it looks at
      // any account: to the person both are a wrong login.
      throw NetworkHttpError.fromDioException(
        e,
        stackTrace: StackTrace.current,
        badRequestErrorCode: DRunErrorCode.invalidCredentials,
        unauthorizedErrorCode: DRunErrorCode.invalidCredentials,
      );
      // throw AuthException('Error during login',
      //     cause: e, errorCode: DRunErrorCode.noUserDetailsFetchedFromServer);
    }
  }

  Future<TokenPair> refreshToken(String refreshToken) async {
    try {
      final response = await _dioClient.post(
        '$apiPath/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(
          extra: {'skipAuth': true},
          receiveTimeout: const Duration(seconds: 70),
          sendTimeout: const Duration(seconds: 40),
        ),
      );

      final tokens = SessionTokensReader.read(response.data);
      return (
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
    } on DioException catch (e, s) {
      logError('Error while refreshing tokens', source: e, stackTrace: s);
      throw NetworkHttpError.fromDioException(
        e,
        stackTrace: StackTrace.current,
      );
    }
  }

  Future<UserSession> getUserProfile(String accessToken) async {
    try {
      final response = await _dioClient.get('$apiPath/myDetails',
          options: Options(
            headers: {
              'Authorization': 'Bearer $accessToken',
            },
            receiveTimeout: const Duration(seconds: 70),
            sendTimeout: const Duration(seconds: 40),
          ));
      final log = ReadLog();
      final session = MyDetailsReader.read(response.data, log);
      log.report();
      return session;
    } on DioException catch (e) {
      throw DException(e.toString(), e);
    } catch (e, s) {
      logError('Error while fetching user details', source: e, stackTrace: s);
      throw AuthException('Error while fetching user details', cause: e);
    }
  }
}
