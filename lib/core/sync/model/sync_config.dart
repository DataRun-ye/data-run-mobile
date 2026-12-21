import 'package:datarunmobile/datasource/readers/read_log.dart';

enum ConflictStrategy {
  serverWins,
  clientWins,
  merge,
  timestamp,
}

class SyncConfig {
  final ConflictStrategy? conflictStrategy;
  final bool deltaOnly;
  final DateTime? lastSync;
  final Map<String, dynamic>? params;

  /// The run's record of what the readers dropped, reported once at the
  /// run's end. Without one, a resource reports its own at its end.
  final ReadLog? readLog;

  SyncConfig(
      {this.conflictStrategy,
      this.deltaOnly = false,
      this.lastSync,
      this.params,
      this.readLog});
}
