import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/commons/custom_widgets/reload_when_shown.dart';
import 'package:datarunmobile/commons/custom_widgets/screen_title.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/update/app_update_check.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/activity_model.dart';
import 'package:datarunmobile/features/activity_forms/application/activities.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/activity_forms/application/current_activity.dart';
import 'package:datarunmobile/features/activity_forms/presentation/activity_forms_view.dart';
import 'package:datarunmobile/features/activity_forms/presentation/places_list_button.dart';
import 'package:datarunmobile/features/data_instance/application/submission_table_service.dart';
import 'package:datarunmobile/features/home/presentation/drawer/app_drawer.dart';
import 'package:datarunmobile/features/home/presentation/phone_clock_warning.dart';
import 'package:datarunmobile/features/home/presentation/phone_data_old.dart';
import 'package:datarunmobile/features/sync/application/start_sync.dart';
import 'package:datarunmobile/features/sync/presentation/sync_progress_line.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// The app's home: the forms of the current activity
/// ([ActivityFormsView]). The activity is the forms' context, not a screen:
/// its name is the bar's title; with several enabled, a ▾ beside it opens
/// a sheet of them, each with its records not sent, and a badge on the ▾
/// says another activity holds some. The home opens on the activity last
/// shown (kept per user, [CurrentActivityStore]), or the first enabled. It
/// reads again after each write to the records and each sync run that
/// stored anything ([SyncManager.configurationChanged]), once it shows.
///
/// The server's `home` setting at "places" opens the current activity's
/// place list over the home, as the app opened an activity before 6.1.3:
/// when the home is created, and when the person switches activity; never
/// on a later read (a setting a sync behind the home stored applies when
/// the home is next created, not over the person's work).
class HomeWrapperPage extends StatefulWidget {
  const HomeWrapperPage({super.key});

  @override
  State<HomeWrapperPage> createState() => _HomeWrapperPageState();
}

class _HomeWrapperPageState extends State<HomeWrapperPage>
    with ReloadWhenShown {
  StreamSubscription<void>? _changes;
  StreamSubscription<void>? _configuration;
  _Home? _home;
  Object? _error;
  bool _loading = false;
  bool _stale = false;

  /// The "places" setting was applied for the current activity: at the
  /// home's first read, or the first after a switch. Later reads leave it.
  bool _placesDecided = false;

  AppDatabase get _db => appLocator<AppDatabase>();

  /// The session's sync, read once: the home outlives it by a few frames
  /// at a session's end.
  final SyncManager _sync = appLocator<SyncManager>();

  CurrentActivityStore get _kept => appLocator<CurrentActivityStore>();

  @override
  void initState() {
    super.initState();
    _reload();
    // The counts follow every write to the stored records; under another
    // screen, once when the home shows again.
    _changes = appLocator<SubmissionTableService>()
        .watchRecordChanges()
        .listen((_) => reloadWhenShown(_reload));
    // What a sync run stored (an activity, a form, a place, a grant): once
    // the home shows.
    _configuration =
        _sync.configurationChanged.listen((_) => reloadWhenShown(_reload));
  }

  @override
  void dispose() {
    _changes?.cancel();
    _configuration?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    if (_loading) {
      _stale = true;
      return;
    }
    _loading = true;
    try {
      do {
        _stale = false;
        final home = await _read();
        if (!mounted) return;
        setState(() {
          _home = home;
          _error = null;
        });
      } while (_stale && mounted);
      _openPlacesIfSet();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      _loading = false;
    }
  }

  Future<_Home> _read() async {
    final enabled = [
      for (final activity in await readActivities(_db))
        if (!activity.disabled) activity,
    ]..sort((a, b) => a.displayLabel.compareTo(b.displayLabel));
    final counts = await readRecordCounts(_db);
    final current = _kept.pick(enabled);
    return _Home(
      activities: enabled,
      current: current,
      counts: counts,
      cards: current == null
          ? const []
          : await readActivityFormCards(_db,
              activityId: current.id, counts: counts[current.id] ?? const {}),
    );
  }

  /// With the server's `home` at "places", the current activity's place
  /// list opens over the home, once: at the first read that finds an
  /// activity, as the app opened an activity before.
  void _openPlacesIfSet() {
    final current = _home?.current;
    if (_placesDecided || current == null || !mounted) return;
    _placesDecided = true;
    if (appSettings.home != HomeLayout.places) return;
    openPlacesList(context, current.id);
  }

  /// Reads the home again after it could not be read, showing the wait.
  void _retry() {
    setState(() {
      _error = null;
      _home = null;
    });
    _reload();
  }

  Future<void> _switchActivity(_Home home) async {
    final s = S.of(context);
    final chosen =
        await showChoiceSheet<String>(context, title: s.switchActivity, [
      for (final activity in home.activities)
        SheetChoice(
          label: activity.displayLabel,
          value: activity.id,
          selected: activity.id == home.current?.id,
          subtitle: switch (notSentIn(home.counts[activity.id])) {
            0 => null,
            final notSent => s.formNotSentCount(notSent),
          },
        ),
    ]);
    if (chosen == null || chosen == home.current?.id || !mounted) return;
    await _kept.keep(chosen);
    _placesDecided = false;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final home = _home;
    final current = home?.current;
    return Scaffold(
      appBar: AppBar(
        title: home == null
            ? null
            : current == null
                ? Text(s.home)
                : _ActivityTitle(
                    name: current.displayLabel,
                    onSwitch: home.activities.length > 1
                        ? () => _switchActivity(home)
                        : null,
                    notSentElsewhere: home.activities.any((activity) =>
                        activity.id != current.id &&
                        notSentIn(home.counts[activity.id]) > 0),
                  ),
        // A thin line while a sync runs behind the home; the ring among
        // the actions opens the run's details.
        bottom: SyncProgressLine(running: _sync.running),
        actions: [
          SyncRunningAction(
              running: _sync.running,
              onPressed: () => openSyncDetails(context)),
          if (home != null && current != null)
            PlacesListButton(
              activityId: current.id,
              // The activity's name gets the bar: at a large text size, or
              // when the name would not fit beside the label, «الأماكن» is
              // an icon.
              compact: PlacesListButton.compactFor(
                  context, current.displayLabel,
                  switcher: home.activities.length > 1),
            ),
        ],
      ),
      drawer: const AppDrawer(),
      body: SafeArea(
        child: AppUpdateCheck(
          // The phone's clock first, when it is wrong: at most 40 % of the
          // screen, its text scrolling inside it beyond; then the phone's
          // data, when it is old. The clock's comes with the server's first
          // answer, often after the home shows: the slot slides open, and
          // the forms under it move down over a moment, not in one frame
          // under the person's finger. Then what the home shows.
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  alignment: AlignmentDirectional.topCenter,
                  // At the full width, empty or not: only the height
                  // grows, never the box from the middle.
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * 0.4),
                          child: const PhoneClockWarning(),
                        ),
                        // The phone's data old: a quiet line under it.
                        const PhoneDataOld(),
                      ],
                    ),
                  ),
                ),
                Expanded(child: _content(home, current)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What the home shows under the bar. A message that names a step
  /// offers it: read again, or sync.
  Widget _content(_Home? home, ActivityModel? current) {
    final s = S.of(context);
    return _error != null
        ? HomeMessage(
            icon: Icons.error_outline,
            text: s.activityFormsCouldNotLoad,
            action: FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: Text(s.retry),
            ),
          )
        : home == null
            ? const Center(child: CircularProgressIndicator())
            : current == null
                ? HomeMessage(
                    icon: Icons.inbox_outlined,
                    text: s.noActivitiesYet,
                    action: const SyncNowButton(),
                  )
                : ActivityFormsView(
                    key: ValueKey('activity-forms-${current.id}'),
                    activityId: current.id,
                    cards: home.cards,
                  );
  }
}

/// What the home shows, read at once.
class _Home {
  const _Home({
    required this.activities,
    required this.current,
    required this.counts,
    required this.cards,
  });

  /// The enabled activities, by name.
  final List<ActivityModel> activities;
  final ActivityModel? current;
  final Map<String, Map<String, FormRecordCounts>> counts;
  final List<ActivityFormCard> cards;
}

/// The current activity's name, the bar's title: on one line, cut with an
/// ellipsis, whole on long-press ([ScreenTitle]). With several activities,
/// a ▾ after it opens their sheet ([onSwitch]), which shows each whole; its
/// badge says another activity holds records not sent.
class _ActivityTitle extends StatelessWidget {
  const _ActivityTitle({
    required this.name,
    required this.onSwitch,
    required this.notSentElsewhere,
  });

  final String name;
  final VoidCallback? onSwitch;
  final bool notSentElsewhere;

  @override
  Widget build(BuildContext context) {
    final onSwitch = this.onSwitch;
    // One activity: its name cut at its end, whole on long-press.
    if (onSwitch == null) {
      return ScreenTitle(key: const ValueKey('activity-name'), title: name);
    }
    // Several: the sheet the ▾ opens shows each whole.
    final text = Text(name,
        key: const ValueKey('activity-name'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis);
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: notSentElsewhere
          ? '${s.switchActivity} · ${s.otherActivitiesNotSent}'
          : s.switchActivity,
      child: InkWell(
        key: const ValueKey('activity-switch'),
        onTap: onSwitch,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: kMinInteractiveDimension),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: text),
                Badge(
                  key: const ValueKey('activity-switch-badge'),
                  isLabelVisible: notSentElsewhere,
                  // The error hue, as dark or light as the bar needs: the
                  // theme's error is the light bar's own shade.
                  backgroundColor: legibleOn(cs.error,
                      AppBarTheme.of(context).backgroundColor ?? cs.primary,
                      ratio: 3),
                  smallSize: 8,
                  child: const Icon(Icons.arrow_drop_down),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
