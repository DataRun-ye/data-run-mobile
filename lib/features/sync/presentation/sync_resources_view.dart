import 'package:datarunmobile/core/sync/model/sync_progress_event.dart';
import 'package:datarunmobile/core/sync_manager/sync_resource_status.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/features/sync/application/sync_resources.controller.dart';
import 'package:datarunmobile/features/sync/presentation/sync_progress_circular_indicator.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// The sync screen, titled «المزامنة». As the session's first sync (and a
/// sync with the server's `backgroundSync` off) it blocks: it starts the
/// run, and leaves for the home when done. As the sync's [details] (from
/// the home's line or the drawer's status), over the home: it starts
/// nothing and shows the run on, or the last; «متابعة في الخلفية» closes
/// it, the run going on, and «إيقاف» stops the run. It says in words what
/// goes on: a run on and how many of its resources updated, or how the
/// last ended; then each resource by its name and its state.
class SyncResourcesView extends ConsumerStatefulWidget {
  const SyncResourcesView({super.key, this.details = false});

  final bool details;

  @override
  ConsumerState<SyncResourcesView> createState() => _SyncResourcesViewState();
}

class _SyncResourcesViewState extends ConsumerState<SyncResourcesView> {
  @override
  void initState() {
    super.initState();
    ref.read(syncResourcesControllerProvider.notifier).details = widget.details;
    if (widget.details) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(syncResourcesControllerProvider.notifier).triggerSync();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(syncResourcesControllerProvider);
    final items = state.resourceStates.values.toList();
    final global = state.globalState;
    final cs = Theme.of(context).colorScheme;
    // The bar's band in the light theme; the page in the dark one, whose
    // primary is a bright yellow.
    final dark = cs.brightness == Brightness.dark;
    final background = dark ? cs.surface : cs.primary;
    final foreground = dark ? cs.onSurface : cs.onPrimary;
    // How the run ended, once recorded: stopped by the person, or not
    // completed. A stop is no failure: nothing to report, «مزامنة الآن» next.
    final ended = global != null && global.completed && !state.runOn;
    final stopped = ended && state.stopped;
    final notCompleted = ended && !stopped && !global.overallState.isSuccess;
    // What did not update, by name: every resource that did not succeed.
    final notUpdated = [
      for (final item in items)
        if (!item.state.isSuccess) Intl.message(item.name),
    ];
    final ButtonStyle overrideFocusColor = ButtonStyle(
      backgroundColor:
          WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
        return states.contains(WidgetState.focused)
            ? cs.primaryContainer
            : cs.primaryContainer;
      }),
    );

    final controller = ref.read(syncResourcesControllerProvider.notifier);
    final details = widget.details;
    final running = global != null && !global.completed;
    // From the details, back to the screen under them; the blocking
    // screen leaves for the home.
    void leave() =>
        details ? Navigator.of(context).maybePop() : controller.leaveSync();
    final quietButton = TextButton.styleFrom(
        foregroundColor: foreground, iconColor: foreground);
    List<Widget> buttons() => [
          // After a failure or a stop the next step, «مزامنة الآن», is the
          // one primary; «الرئيسية» steps back to a text button.
          if (notCompleted || stopped)
            ElevatedButton.icon(
              style: overrideFocusColor,
              onPressed: controller.retryFailed,
              icon: const Icon(Icons.refresh),
              label: Text(S.of(context).syncNow),
            ),
          if (running && details) ...[
            // The details close, the run going on; «إيقاف» stops it.
            ElevatedButton.icon(
              key: const ValueKey('sync-in-background'),
              style: overrideFocusColor,
              onPressed: leave,
              icon: const Icon(Icons.home),
              label: Text(S.of(context).syncInBackground),
            ),
            TextButton.icon(
              key: const ValueKey('sync-stop'),
              style: quietButton,
              onPressed: () {
                controller.stopSync();
                leave();
              },
              icon: const Icon(Icons.stop_circle_outlined),
              label: Text(S.of(context).syncStop),
            ),
          ] else if (running)
            // The blocking screen: home leaves the run on; cancel stops it.
            ElevatedButton.icon(
              style: overrideFocusColor,
              onPressed: controller.cancelSync,
              icon: const Icon(Icons.close),
              label: Text(S.of(context).cancelSyncing),
            )
          else if (notCompleted || stopped)
            TextButton.icon(
              style: quietButton,
              onPressed: leave,
              icon: const Icon(Icons.home),
              label: Text(S.of(context).home),
            )
          else
            ElevatedButton.icon(
              style: overrideFocusColor,
              onPressed: leave,
              icon: const Icon(Icons.home),
              label: Text(S.of(context).home),
            ),
        ];

    final textTheme = Theme.of(context).textTheme;
    // What goes on, in words: a run on, with how many of its resources
    // updated; or one that completed.
    final heading = running
        ? [
            S.of(context).syncRunning,
            S.of(context).syncProgressCount(
                (global.completedResources ?? 0) - global.failedResources,
                global.totalResources),
          ]
        : ended && global.overallState.isSuccess
            ? [S.of(context).syncCompleted]
            : const <String>[];

    return Scaffold(
      // Its name, on the screen's own band; the details' back closes them,
      // the run going on, as «متابعة في الخلفية» does.
      appBar: AppBar(
        title: Text(S.of(context).syncTitle),
        automaticallyImplyLeading: details,
        backgroundColor: background,
        foregroundColor: foreground,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        // The ring, the words, the buttons and the rows scroll as one: with
        // every resource failed at a large text size on a small phone, the
        // words alone outgrew the screen and «مزامنة الآن» was cut off.
        child: ColoredBox(
          color: background,
          child: CustomScrollView(
            slivers: [
              if (global != null)
                SliverToBoxAdapter(
                    child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
                    child: SyncProgressCircularIndicator(
                      syncProgressInfo: global,
                      color: foreground,
                      progressColor: dark ? cs.primary : cs.inversePrimary,
                      // The error hue, as dark or light as the band needs:
                      // the light theme's error is its bar's own shade.
                      failureColor: legibleOn(cs.error, background, ratio: 3),
                      stopped: stopped,
                    ),
                  ),
                  for (final (index, line) in heading.indexed)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          16, 0, 16, index == heading.length - 1 ? 12 : 4),
                      child: Text(
                        line,
                        key: ValueKey('sync-heading-$index'),
                        textAlign: TextAlign.center,
                        style: (index == 0
                                ? textTheme.titleMedium
                                : textTheme.bodyMedium)
                            ?.copyWith(color: foreground),
                      ),
                    ),
                  // That the person stopped it.
                  if (stopped)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        S.of(context).syncStoppedByYou,
                        key: const ValueKey('sync-stopped'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: foreground),
                      ),
                    ),
                  // That it did not complete, what did not update, and the
                  // next step, in plain words.
                  if (notCompleted)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        children: [
                          Text(
                            S.of(context).syncNotCompleted,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: foreground),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            [
                              if (notUpdated.isNotEmpty)
                                S.of(context).syncNotCompletedWhat(notUpdated
                                    .join(S.of(context).listSeparator)),
                              S.of(context).syncNotCompletedNext,
                            ].join(' '),
                            key: const ValueKey('sync-not-completed-next'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: foreground),
                          ),
                        ],
                      ),
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: buttons(),
                  ),
                ])),
              // The details before any run this session: a way back.
              if (global == null && details)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(child: Wrap(children: buttons())),
                  ),
                ),
              // Each resource's row.
              SliverPadding(
                padding: const EdgeInsets.all(12),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) => _AnimatedGridSyncCard(
                    key: ValueKey('sync-row-${items[i].name}'),
                    status: items[i],
                    stopped: stopped,
                    delay: Duration(milliseconds: 100 * i),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A resource's row: its name, and its state in words (waiting its turn,
/// updating, updated, not updated, or stopped when the person stopped the
/// run), with the state's icon.
class _AnimatedGridSyncCard extends StatefulWidget {
  const _AnimatedGridSyncCard({
    Key? key,
    required this.status,
    required this.stopped,
    required this.delay,
  }) : super(key: key);
  final SyncResourceStatus status;

  /// The person stopped the run: a resource it did not reach was stopped.
  final bool stopped;
  final Duration delay;

  @override
  _AnimatedGridSyncCardState createState() => _AnimatedGridSyncCardState();
}

class _AnimatedGridSyncCardState extends State<_AnimatedGridSyncCard> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = widget.status.state;
    final isSuccess = state == SyncProgressState.SUCCEEDED;
    final isStopped = state == SyncProgressState.CANCELLED && widget.stopped;
    final isError = !isStopped &&
        (state == SyncProgressState.FAILED ||
            state == SyncProgressState.PARTIAL_ERROR ||
            state == SyncProgressState.CANCELLED);
    final cs = Theme.of(context).colorScheme;
    final accentColor = isSuccess || isStopped
        ? cs.onSurfaceVariant
        : isError
            ? cs.error
            : Theme.of(context).colorScheme.primary;
    final word = switch (state) {
      SyncProgressState.ENQUEUED => s.syncResourceWaiting,
      SyncProgressState.RUNNING => s.syncResourceRunning,
      SyncProgressState.SUCCEEDED => s.syncResourceUpdated,
      _ when isStopped => s.syncResourceStopped,
      _ => s.syncResourceNotUpdated,
    };

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: _visible ? 1 : 0,
      child: Card(
        // A card on the page in the dark theme, where the dimmest surface
        // is the page's own.
        color: cs.brightness == Brightness.dark
            ? cs.surfaceContainerHigh
            : cs.surfaceDim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 9, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Icon(
                isSuccess
                    ? Icons.check_circle
                    : isError
                        ? Icons.error
                        : isStopped
                            ? Icons.pause_circle_outline
                            : state == SyncProgressState.ENQUEUED
                                ? Icons.schedule
                                : Icons.sync,
                size: 18,
                color: accentColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  Intl.message(widget.status.name),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontSize: 13.0, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              // The state in words, where a bare count of what it saved
              // stood.
              Text(
                word,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
