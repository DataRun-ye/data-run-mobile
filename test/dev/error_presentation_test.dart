import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/exception/d_exception.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/exception/server_failure.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/features/form_submission/presentation/form_flow_bootstrapper.dart';
import 'package:datarunmobile/features/form_ui_elements/presentation/get_error_widget.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await S.load(const Locale('en'));
  });

  test('connection and timeout failures use readable localized messages', () {
    final request = RequestOptions(path: '/api/v1/config');
    final connection = DioException(
      requestOptions: request,
      type: DioExceptionType.connectionError,
      message: 'SocketException: host lookup failed for api.example.test',
    );
    final timeout = DioException(
      requestOptions: request,
      type: DioExceptionType.receiveTimeout,
      message: 'receiveTimeout after 30000 ms',
    );

    expect(
      ErrorMessage.getMessage(connection),
      S.current.networkConnectionFailed,
    );
    expect(ErrorMessage.getMessage(timeout), S.current.networkTimeout);
    expect(ErrorMessage.getMessage(connection), isNot(contains('/api/v1')));
    expect(
        ErrorMessage.getMessage(connection), isNot(contains('DioException')));
  });

  test('login 401 is presented as invalid credentials', () {
    final request = RequestOptions(path: '/api/v1/authenticate');
    final error = NetworkHttpError.fromDioException(
      DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: request,
          statusCode: 401,
          data: const {'detail': 'Bad credentials'},
        ),
      ),
      unauthorizedErrorCode: DRunErrorCode.invalidCredentials,
    );

    expect(error.errorCode, DRunErrorCode.invalidCredentials);
    expect(ErrorMessage.getMessage(error), S.current.authInvalidCredentials);
  });

  test('server failures do not expose internal server details', () {
    final request = RequestOptions(path: '/api/v1/dataSubmission');
    final error = NetworkHttpError.error(
      Response<dynamic>(
        requestOptions: request,
        statusCode: 500,
        data: const {
          'detail': 'NullPointerException at DataSubmissionService.java:214',
        },
      ),
    );

    expect(error.errorCode, DRunErrorCode.serverError);
    expect(ErrorMessage.getMessage(error), S.current.generalErrorMessage);
    expect(
      ErrorMessage.getMessage(error),
      isNot(contains('NullPointerException')),
    );
  });

  test(
      'a request refused with no text, a 400, 406, 409 or 422, says the '
      'generic message, never that a form has errors', () {
    final request = RequestOptions(path: '/api/v1/dataSubmission');
    for (final status in [400, 406, 409, 422]) {
      final error = NetworkHttpError.error(
        Response<dynamic>(requestOptions: request, statusCode: status),
      );
      expect(ErrorMessage.getMessage(error), S.current.generalErrorMessage,
          reason: '$status');
    }
  });

  test(
      'a 400 whose text names no known code keeps the text for support, '
      'and says the generic message in the person\'s language, never the '
      'server\'s English', () {
    final request = RequestOptions(path: '/api/v1/dataSubmission');
    final error = NetworkHttpError.error(
      Response<dynamic>(
        requestOptions: request,
        statusCode: 400,
        data: const {
          'error': {
            'error_code': 'SUBMISSION_INVALID',
            'message': 'The submission contains invalid values',
          },
        },
      ),
    );

    expect(error.errorCode, DRunErrorCode.badRequest);
    expect(error.serverMessage, 'The submission contains invalid values');
    expect(ErrorMessage.getMessage(error), S.current.generalErrorMessage);
  });

  test('current nested server failure shape retains code and fallback detail',
      () {
    final failure = ServerFailure.fromResponseData(const {
      'error': {
        'error_code': 'E4112',
        'message': 'Submission abc form and formVersionId must be present',
      },
    });

    expect(failure.code, 'E4112');
    expect(
      failure.detail,
      'Submission abc form and formVersionId must be present',
    );
    expect(failure.arguments, isEmpty);
  });

  test('future structured server failure retains arguments and trace id', () {
    final failure = ServerFailure.fromResponseData(const {
      'status': 400,
      'code': 'E4114',
      'args': ['team-1', 'submission-1'],
      'detail': 'fallback English',
      'traceId': 'trace-123',
    });

    expect(failure.code, 'E4114');
    expect(failure.arguments, ['team-1', 'submission-1']);
    expect(failure.detail, 'fallback English');
    expect(failure.traceId, 'trace-123');
  });

  test('known submission codes use mobile localization over server text', () {
    final request = RequestOptions(path: '/api/v1/dataSubmission/bulk');
    final error = NetworkHttpError.error(
      Response<dynamic>(
        requestOptions: request,
        statusCode: 400,
        data: const {
          'error': {
            'error_code': 'E4122',
            'message': 'You may not submit form abc for assignment def',
          },
        },
      ),
    );

    expect(error.serverFailure?.code, 'E4122');
    expect(ErrorMessage.getMessage(error), S.current.submissionFormNotAllowed);
    expect(ErrorMessage.getMessage(error), isNot(contains('abc')));
  });

  test('active server domain codes have explicit mobile messages', () {
    final expectedMessages = <String, String>{
      'E3000': S.current.authSessionExpired,
      'E3001': S.current.permissionDenied,
      'E3002': S.current.permissionDenied,
      'E3003': S.current.permissionDenied,
      'E3004': S.current.permissionDenied,
      'E3005': S.current.permissionDenied,
      'E3006': S.current.submissionTeamUnavailable,
      'E4110': S.current.submissionRejected,
      'E4114': S.current.submissionTeamAccessDenied,
    };

    for (final entry in expectedMessages.entries) {
      final request = RequestOptions(path: '/api/v1/dataSubmission/bulk');
      final error = NetworkHttpError.error(
        Response<dynamic>(
          requestOptions: request,
          statusCode: 400,
          data: {
            'error': {
              'error_code': entry.key,
              'message': 'server fallback for ${entry.key}',
            },
          },
        ),
      );

      expect(
        ErrorMessage.getMessage(error),
        entry.value,
        reason: '${entry.key} should use its mobile localization',
      );
    }
  });

  test('known access codes use the active Arabic localization', () async {
    await S.load(const Locale('ar'));
    final request = RequestOptions(path: '/api/v1/dataSubmission/bulk');
    final error = NetworkHttpError.error(
      Response<dynamic>(
        requestOptions: request,
        statusCode: 400,
        data: const {
          'error': {
            'error_code': 'E4114',
            'message': 'your user is not part of team-1',
          },
        },
      ),
    );

    expect(
      ErrorMessage.getMessage(error),
      S.current.submissionTeamAccessDenied,
    );
    expect(ErrorMessage.getMessage(error), isNot(contains('team-1')));
  });

  test('plain string and RFC problem details remain compatible', () {
    expect(
      ServerFailure.fromResponseData(' refresh failed ').detail,
      'refresh failed',
    );
    final problem = ServerFailure.fromResponseData(const {
      'type': 'problem',
      'title': 'Bad Request',
      'detail': 'The request has an actionable problem',
      'requestId': 'request-123',
    });

    expect(problem.code, isNull);
    expect(problem.detail, 'The request has an actionable problem');
    expect(problem.traceId, 'request-123');
  });

  test('stored failures localize at display time in the active locale',
      () async {
    const failure = FailureSnapshot(
      errorCode: DRunErrorCode.networkConnectionFailed,
    );
    final stored = failure.encode();

    expect(
      submissionSyncFailureMessage(stored),
      S.current.networkConnectionFailed,
    );

    await S.load(const Locale('ar'));
    expect(
      submissionSyncFailureMessage(stored),
      S.current.networkConnectionFailed,
    );
  });

  test('stored server codes retain domain localization', () {
    final failure = FailureSnapshot.fromServerResponse(
      const {
        'error_code': 'E4122',
        'message': 'You may not submit form abc for assignment def',
      },
      errorCode: DRunErrorCode.badRequest,
    );

    expect(
      submissionSyncFailureMessage(failure.encode()),
      S.current.submissionFormNotAllowed,
    );
  });

  test('legacy raw sync errors use a safe generic message', () {
    const legacy =
        'DioException [receive timeout]: receiveTimeout after 100 seconds';

    expect(
        submissionSyncFailureMessage(legacy), S.current.submissionServerError);
    expect(
        submissionSyncFailureMessage(legacy), isNot(contains('DioException')));
  });

  testWidgets('shared async error widget does not render raw exceptions',
      (tester) async {
    final error = DioException(
      requestOptions: RequestOptions(path: '/api/v1/forms'),
      type: DioExceptionType.connectionError,
      message: 'SocketException: internal.example.test',
    );

    await tester.pumpWidget(
      _localizedTestApp(Scaffold(body: getErrorWidget(error, null))),
    );

    expect(find.textContaining(S.current.networkConnectionFailed), findsOne);
    expect(find.textContaining('SocketException'), findsNothing);
    expect(find.textContaining('internal.example.test'), findsNothing);
  });

  testWidgets('form bootstrap does not render its internal failure',
      (tester) async {
    await tester.pumpWidget(
      _localizedTestApp(const FormFlowBootstrapper()),
    );
    await tester.pump();

    // Under «تعذّر فتح الاستمارة», what to do, in words: no internals.
    expect(find.text(S.current.openingFormFailed), findsOne);
    expect(find.text(S.current.generalErrorMessage), findsOne);
    expect(find.textContaining('pass form id'), findsNothing);
  });

  test('canceled requests are explicitly non-reportable', () {
    final error = NetworkHttpError.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/config'),
        type: DioExceptionType.cancel,
      ),
    );

    expect(error.shouldShowMessage, isFalse);
  });

  test('network failures use the active Arabic localization', () async {
    await S.load(const Locale('ar'));
    final error = DioException(
      requestOptions: RequestOptions(path: '/api/v1/config'),
      type: DioExceptionType.connectionError,
      message: 'SocketException: Network unreachable',
    );

    expect(ErrorMessage.getMessage(error), S.current.networkConnectionFailed);
    expect(ErrorMessage.getMessage(error), isNot(contains('SocketException')));
  });

  test('short string causes do not break exception formatting', () {
    expect(
      const DException('Request failed', 'short').toString(),
      "Request failed(source: 'short')",
    );
  });
}

Widget _localizedTestApp(Widget home) => MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: home,
    );
