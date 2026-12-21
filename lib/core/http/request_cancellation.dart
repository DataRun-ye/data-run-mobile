import 'dart:async';

import 'package:dio/dio.dart';

/// Cancels the requests one piece of work makes, wherever in it they are
/// made, without a token passed through every call: [run] runs the work in
/// a zone that holds its [CancelToken], and the app's HTTP client
/// (`DefaultHttpAdapter`) gives every request made in that zone the token
/// ([current]). Cancelling the token ends each such request in flight at
/// once, with a cancel error, instead of when the server answers.
///
/// The session's sync runs each run this way, so its cancel (the sync
/// screen's, or the session's end) never waits for a download.
abstract final class RequestCancellation {
  static final Object _key = Object();

  /// Runs [work] so that every request it makes through the app's HTTP
  /// client is cancelled with [token].
  static Future<T> run<T>(CancelToken token, Future<T> Function() work) =>
      runZoned(work, zoneValues: {_key: token});

  /// The token of the work this code runs in; null outside any.
  static CancelToken? get current => Zone.current[_key] as CancelToken?;
}
