import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/sync_manager/sync_progress_global_state.dart';
import 'package:datarunmobile/core/sync_manager/sync_resource_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stacked_services/stacked_services.dart';

final syncResourcesControllerProvider =
    NotifierProvider.autoDispose<SyncResourcesController, SyncResourcesState>(
  SyncResourcesController.new,
);

/// What the sync screen shows: the session's sync as it is now.
class SyncResourcesState {
  const SyncResourcesState({
    this.globalState,
    this.resourceStates = const {},
  });

  /// The session's sync now: its current run, or its last; nothing before
  /// its first.
  factory SyncResourcesState.of(SyncManager sync) => SyncResourcesState(
        globalState: sync.hasRun ? sync.globalState : null,
        resourceStates: sync.resourceStates,
      );

  final SyncProgressGlobalState? globalState;
  final Map<String, SyncResourceStatus> resourceStates;
}

/// The sync screen's view of the session's one sync ([SyncManager]), which
/// it observes and does not own: the screen starts a run when none is on,
/// and joins one that is (a run behind the home); leaving the screen leaves
/// the run on. Only «إيقاف» stops it ([cancelSync]).
class SyncResourcesController extends Notifier<SyncResourcesState> {
  late final SyncManager _manager;
  late final NavigationService _navigationService;
  StreamSubscription<SyncProgressEvent>? _progressSubscription;
  Timer? _completionNavigation;
  bool _completionHandled = false;

  @override
  SyncResourcesState build() {
    _manager = appLocator<SyncManager>();
    _navigationService = appLocator<NavigationService>();
    _progressSubscription = _manager.progressStream.listen(_onProgress);

    ref.onDispose(() {
      _completionNavigation?.cancel();
      unawaited(_progressSubscription?.cancel());
    });

    return SyncResourcesState.of(_manager);
  }

  /// Starts a run of every resource, or joins the one on.
  Future<void> triggerSync() async {
    _completionHandled = false;
    final run = _manager.syncAll();
    state = SyncResourcesState.of(_manager);
    try {
      await run;
    } catch (_) {
      // Individual resource failures are reported through the progress stream.
    }
  }

  Future<void> retryFailed() async {
    if (_manager.retryableResourceCount == 0) return;
    _completionHandled = false;
    final run = _manager.retryFailed();
    state = SyncResourcesState.of(_manager);
    try {
      await run;
    } catch (_) {
      // Resource failures are projected through the progress stream.
    }
  }

  /// Home, the run left on.
  void leaveSync() {
    _navigationService.clearStackAndShow(Routes.homeWrapperPage);
  }

  /// Stops the run after its in-flight resource, then home.
  void cancelSync() {
    _manager.cancel();
    leaveSync();
  }

  void _onProgress(SyncProgressEvent event) {
    final shown = SyncResourcesState.of(_manager);
    state = shown;
    final globalState = shown.globalState;

    if (globalState == null ||
        !globalState.completed ||
        !globalState.overallState.isSuccess ||
        _completionHandled) {
      return;
    }
    _completionHandled = true;
    _completionNavigation = Timer(const Duration(seconds: 2), () {
      if (ref.mounted) leaveSync();
    });
  }
}
