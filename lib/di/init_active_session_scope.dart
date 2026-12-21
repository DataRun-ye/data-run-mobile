import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync/sync_metadata_repository.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/abstract_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/activity_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/assignment_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/form_template_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/option_set_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/org_unit_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/ou_level_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/project_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/reference_entry_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/team_datasource.dart';
import 'package:datarunmobile/datasource/remote_data_sources/user_form_permission_datasource.dart';
import 'package:datarunmobile/features/form_submission/application/form_scope.dart';
import 'package:get_it/get_it.dart';

GetIt registerUserConfigurationDatasources(GetIt getIt) {
  getIt.registerFactory<AbstractDatasource<dynamic>>(ProjectDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(ActivityDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(OuLevelDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(OrgUnitDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(OptionSetDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(
    DataFormTemplateDatasource.new,
  );
  getIt.registerFactory<AbstractDatasource<dynamic>>(TeamDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(
    UserFormAccessesDatasource.new,
  );
  getIt.registerFactory<AbstractDatasource<dynamic>>(AssignmentDatasource.new);
  getIt.registerFactory<AbstractDatasource<dynamic>>(
    () => ReferenceEntryDatasource(
      getIt<AppDatabase>(),
      getIt<HttpClient<dynamic>>(),
      anyFormOpen: anyFormOpen,
    ),
  );

  return getIt;
}

/// Registers the session's one sync in [getIt]'s current scope, the
/// session's, after its resources ([registerUserConfigurationDatasources]).
/// Every trigger starts it and every screen observes it; it goes with the
/// scope, once the session's operations are over.
///
/// The sync reads its resources from this scope by its name: a sync built
/// while a form is open, whose scope is then on top and holds none, still
/// syncs every one of them.
void registerSessionSync(
  GetIt getIt, {
  required SessionOperationTracker operationTracker,
}) {
  final sessionScope = getIt.currentScopeName;
  getIt.registerLazySingleton<SyncManager>(
    () => SyncManager(
      operationTracker: operationTracker,
      settings: getIt<AppSettingsReader>(),
      metadata: getIt<SyncMetadataRepository>(),
      resources: getIt.getAll<AbstractDatasource<dynamic>>(
        onlyInScope: sessionScope,
      ),
    ),
    dispose: (sync) => sync.onDispose(),
  );
}
