import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/exception/network_exceptions.dart';
import 'package:datarunmobile/core/exception/server_failure.dart';
import 'package:dio/dio.dart';

class RevokeTokenException extends DioException {
  RevokeTokenException({required super.requestOptions});
}

/// Whether [error] says the server was not reached: no connection, or a
/// connect, send or receive timeout. Every request of a sync run after it
/// would wait out the same timeout, so the run stops there.
bool isConnectionFailure(Object error) {
  if (error is NetworkHttpError) return error.httpErrorCode == null;
  return error is DioException &&
      (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout);
}

class NetworkHttpError extends NetworkException {
  NetworkHttpError._(
    String message, {
    String? url,
    this.serverFailure,
    bool shouldShowMessage = true,
    DErrorComponent? errorComponent = DErrorComponent.Server,
    super.httpErrorCode,
    super.cause,
    super.stackTrace,
    required super.errorCode,
  }) : super(message,
            shouldShowMessage: shouldShowMessage,
            url: url,
            errorComponent: errorComponent);

  factory NetworkHttpError.error(
    Response<dynamic>? response, {
    StackTrace? stackTrace,
    Object? cause,
    DRunErrorCode badRequestErrorCode = DRunErrorCode.badRequest,
    DRunErrorCode unauthorizedErrorCode = DRunErrorCode.unauthorized,
  }) {
    final statusCode = response?.statusCode;
    final serverFailure = ServerFailure.fromResponseData(response?.data);
    final message = [
      if (statusCode != null) 'HTTP $statusCode',
      if (serverFailure.code != null) serverFailure.code,
      if (serverFailure.detail != null) serverFailure.detail,
      if (statusCode == null &&
          serverFailure.code == null &&
          serverFailure.detail == null)
        'HTTP request failed',
    ].join(': ');
    final errorCode = switch (statusCode) {
      400 => badRequestErrorCode,
      401 => unauthorizedErrorCode,
      403 => DRunErrorCode.forbidden,
      404 => DRunErrorCode.notFound,
      406 || 409 => DRunErrorCode.invalidData,
      422 => DRunErrorCode.validationError,
      final int code when code >= 500 => DRunErrorCode.serverError,
      _ => DRunErrorCode.badResponse,
    };

    return NetworkHttpError._(
      message,
      url: response?.requestOptions.path,
      serverFailure: serverFailure,
      httpErrorCode: statusCode,
      errorCode: errorCode,
      stackTrace: stackTrace,
      cause: cause,
    );
  }

  factory NetworkHttpError.fromDioException(
    DioException error, {
    StackTrace? stackTrace,
    DRunErrorCode badRequestErrorCode = DRunErrorCode.badRequest,
    DRunErrorCode unauthorizedErrorCode = DRunErrorCode.unauthorized,
  }) {
    if (error.response != null) {
      return NetworkHttpError.error(
        error.response,
        stackTrace: stackTrace,
        cause: error,
        badRequestErrorCode: badRequestErrorCode,
        unauthorizedErrorCode: unauthorizedErrorCode,
      );
    }

    final (errorCode, shouldShowMessage) = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        (DRunErrorCode.networkTimeout, true),
      DioExceptionType.connectionError => (
          DRunErrorCode.networkConnectionFailed,
          true
        ),
      DioExceptionType.badCertificate => (DRunErrorCode.badCertificate, true),
      DioExceptionType.cancel => (DRunErrorCode.unexpected, false),
      DioExceptionType.badResponse => (DRunErrorCode.badResponse, true),
      DioExceptionType.unknown => (DRunErrorCode.unexpected, true),
    };

    return NetworkHttpError._(
      error.message ?? error.type.name,
      url: error.requestOptions.path,
      shouldShowMessage: shouldShowMessage,
      errorCode: errorCode,
      stackTrace: stackTrace,
      cause: error,
    );
  }

  final ServerFailure? serverFailure;

  String? get serverMessage => serverFailure?.detail;
}
