sealed class NetworkResponse<Model> {
  const NetworkResponse._();

  factory NetworkResponse.noData(String errorText) = NoData;

  factory NetworkResponse.ok(Model data) = Ok;

  factory NetworkResponse.invalidParameters(String message) = InvalidParameters;

  factory NetworkResponse.noAuth(String message) = NoAuth;

  factory NetworkResponse.noAccess(String message) = NoAccess;

  factory NetworkResponse.badRequest(String message) = BadRequest;

  factory NetworkResponse.notFound(String message) = NotFound;

  factory NetworkResponse.conflict(String message) = Conflict;
}

class Ok<Model> extends NetworkResponse<Model> {
  Ok(this.data) : super._();

  final Model data;
}

class InvalidParameters<Model> extends NetworkResponse<Model> {
  InvalidParameters(this.message) : super._();

  final String message;
}

class NoAuth<Model> extends NetworkResponse<Model> {
  NoAuth(this.message) : super._();

  final String message;
}

class NoAccess<Model> extends NetworkResponse<Model> {
  NoAccess(this.message) : super._();

  final String message;
}

class BadRequest<Model> extends NetworkResponse<Model> {
  BadRequest(this.message) : super._();

  final String message;
}

class NotFound<Model> extends NetworkResponse<Model> {
  NotFound(this.message) : super._();

  final String message;
}

class Conflict<Model> extends NetworkResponse<Model> {
  Conflict(this.message) : super._();

  final String message;
}

class NoData<Model> extends NetworkResponse<Model> {
  NoData(this.message) : super._();

  final String message;
}
