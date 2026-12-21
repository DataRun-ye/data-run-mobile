import 'package:datarunmobile/core/sync/model/sync_config.dart';
import 'package:datarunmobile/core/sync/sync_logger.dart';
import 'package:drift/drift.dart';

abstract class AbstractDatasource<D> {
  /// Fetches this resource and stores it on the phone.
  ///
  /// [isCancelled] says whether the sync run was cancelled since it started:
  /// the sync screen's «إيقاف والمزامنة لاحقًا», or the session's end.
  /// Leaving the sync screen does not cancel it. The sync manager checks it
  /// between resources; a resource that takes long checks it between its
  /// own steps.
  Future<List<Insertable<D>>> syncWithRemote({
    SyncConfig? options,
    ProgressCallback? progressCallback,
    bool Function()? isCancelled,
  });

  String get resourceName;

  String get resourcePath => '$resourceName?paged=false';
}
