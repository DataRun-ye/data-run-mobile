import 'dart:async';

import 'package:datarunmobile/core/exception/session_expired_exception.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SessionOperationTracker {
  var _activeOperations = 0;
  var _acceptingOperations = true;
  Completer<void>? _idleCompleter;
  final _stoppingListeners = <void Function()>[];

  /// Calls [listener] as the session starts ending, before it waits for
  /// its operations: the sync cancels its requests in flight then.
  void addStoppingListener(void Function() listener) =>
      _stoppingListeners.add(listener);

  void removeStoppingListener(void Function() listener) =>
      _stoppingListeners.remove(listener);

  Future<T> track<T>(Future<T> Function() operation) async {
    if (!_acceptingOperations) {
      throw SessionExpiredException('The active session is ending');
    }

    _activeOperations++;
    try {
      return await operation();
    } finally {
      _activeOperations--;
      if (_activeOperations == 0) {
        _idleCompleter?.complete();
        _idleCompleter = null;
      }
    }
  }

  /// Whether the session is ending: no operation starts, and a long one
  /// (the sync) stops at its next step.
  bool get isStopping => !_acceptingOperations;

  Future<void> stopAndWaitForIdle() {
    if (_acceptingOperations) {
      _acceptingOperations = false;
      for (final listener in List.of(_stoppingListeners)) {
        listener();
      }
    }
    if (_activeOperations == 0) return Future.value();
    return (_idleCompleter ??= Completer<void>()).future;
  }

  void resume() {
    if (_activeOperations != 0) {
      throw StateError('Cannot start a session while operations are active');
    }
    _acceptingOperations = true;
  }
}
