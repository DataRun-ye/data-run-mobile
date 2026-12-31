import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/core/network/if_online_abstract.provider.dart';
import 'package:datarunmobile/features/sync/application/start_sync.dart';
import 'package:datarunmobile/features/activity_forms/application/activity_forms.dart';
import 'package:datarunmobile/features/activity_forms/presentation/start_new_record.dart';
import 'package:datarunmobile/features/form_summary/presentation/form_summary_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An activity's forms, one card each ([readActivityFormCards]): a tap, or
/// its «الملخص», opens the form's summary; its «إضافة سجل» starts a new record
/// ([startNewRecord]).
class ActivityFormsView extends StatelessWidget {
  const ActivityFormsView({
    super.key,
    required this.activityId,
    required this.cards,
  });

  final String activityId;
  final List<ActivityFormCard> cards;

  /// A card's narrowest width before the cards go side by side.
  static const _cardWidth = 360.0;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return _Message(
        key: const ValueKey('activity-no-forms'),
        icon: Icons.description_outlined,
        text: S.of(context).activityNoForms,
        action: const SyncNowButton(),
      );
    }
    // On a wide screen the cards go side by side, as many as fit.
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final columns =
          (constraints.maxWidth / _cardWidth).floor().clamp(1, 3).toInt();
      final width = (constraints.maxWidth - gap * (columns + 1)) / columns;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(gap),
        child: Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              if (card.onPhone)
                SizedBox(
                  width: width,
                  child: _FormCard(
                      key: ValueKey('form-card-${card.formId}'),
                      activityId: activityId,
                      card: card),
                ),
            // The forms granted but not on the phone: one card for all.
            if (cards.where((card) => !card.onPhone).length case final missing
                when missing > 0)
              SizedBox(
                width: width,
                child: _MissingFormsCard(
                    key: const ValueKey('forms-not-on-phone'), count: missing),
              ),
          ],
        ),
      );
    });
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({super.key, required this.activityId, required this.card});

  final String activityId;
  final ActivityFormCard card;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final label = card.label!;
    final counts = card.counts;
    void openSummary() => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              FormSummaryScreen(activityId: activityId, formId: card.formId),
        ));
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: openSummary,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium),
              // Each count only when there is something to count, as the
              // unsent one: «اليوم 0» on every card said nothing.
              if (counts.today > 0 || counts.notSent > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (counts.today > 0)
                      Text(s.formTodayCount(counts.today),
                          key: const ValueKey('form-card-today'),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: cs.onSurfaceVariant)),
                    if (counts.notSent > 0)
                      DecoratedBox(
                        key: const ValueKey('form-card-not-sent'),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          child: Text(s.formNotSentCount(counts.notSent),
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: cs.onSecondaryContainer)),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              // Two labelled actions at the card's end: the summary, which
              // a tap anywhere on the card also opens, and «إضافة سجل», the
              // card's main one. They stack when they do not fit side by
              // side (a large text size).
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 8,
                overflowSpacing: 4,
                children: [
                  TextButton(
                    key: const ValueKey('form-card-summary'),
                    onPressed: openSummary,
                    child: Text(s.summaryAction),
                  ),
                  if (card.canAdd)
                    FilledButton.tonalIcon(
                      key: const ValueKey('form-card-add'),
                      onPressed: () => startNewRecord(context,
                          activityId: activityId,
                          formId: card.formId,
                          formLabel: label),
                      icon: const Icon(Icons.add),
                      label: Text(s.newRecord),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The forms granted in the activity but not on this phone, [count] of
/// them, as one card: none opens until a sync brings it, which the card's
/// one action, «مزامنة الآن», starts ([SyncNowButton]).
class _MissingFormsCard extends StatelessWidget {
  const _MissingFormsCard({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 12, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: const EdgeInsetsDirectional.only(start: 16),
              leading: Icon(Icons.cloud_download_outlined,
                  color: cs.onSurfaceVariant),
              title: Text(s.formsNotOnPhone(count),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: cs.onSurfaceVariant)),
              subtitle: Text(s.formNotOnPhoneNext,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: cs.onSurfaceVariant)),
            ),
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SyncNowButton(tonal: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// «مزامنة الآن»: the sync the drawer's «مزامنة الآن» starts, run as an
/// automatic one is ([startSyncNow]): behind the home, its bar's line and
/// ring showing it; the sync screen only when the server's
/// `backgroundSync` is off (and the first sync after login, which is not
/// this button's). Offline, it says to connect first and starts none.
/// Behind the home it says so in a snack bar, «بدأت المزامنة», or
/// «المزامنة جارية» when it joins a run on, with «التفاصيل», which opens
/// the sync's details: the button itself does not change. [tonal] on a
/// card, as the card's «إضافة سجل».
///
/// It asks whether the phone reaches the server when it shows, and again
/// at a tap when it did not then ([isOnlineNowProvider]): never every 3 s
/// while it shows.
class SyncNowButton extends ConsumerWidget {
  const SyncNowButton({super.key, this.tonal = false});

  final bool tonal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    // Known only once the connection has been checked: until then a tap
    // starts the sync, which says itself when it cannot reach the server.
    final online = ref.watch(isOnlineNowProvider).value;
    Future<void> sync() async {
      var reachable = online;
      if (reachable == false) {
        // Offline when it showed: it may be back.
        ref.invalidate(isOnlineNowProvider);
        reachable = await ref
            .read(isOnlineNowProvider.future)
            .catchError((Object _) => false);
      }
      if (!context.mounted) return;
      if (reachable == false) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.noConnectionMessage)));
        return;
      }
      final joins = appLocator<SyncManager>().isRunning;
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      if (!startSyncNow()) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(joins ? s.syncAlreadyRunning : s.syncStarted),
          action: SnackBarAction(
              label: s.syncDetails,
              onPressed: () => openSyncDetailsOn(navigator)),
        ));
    }

    const icon = Icon(Icons.sync);
    final label = Text(s.syncNow);
    return tonal
        ? FilledButton.tonalIcon(onPressed: sync, icon: icon, label: label)
        : FilledButton.icon(onPressed: sync, icon: icon, label: label);
  }
}

/// A plain message in the middle of the screen: what is the case, and what
/// to do, with the button that does it ([action]) when the message names
/// a step the person can take from here.
class _Message extends StatelessWidget {
  const _Message(
      {super.key, required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 40,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(text,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge),
              if (action case final action?) ...[
                const SizedBox(height: 16),
                action,
              ],
            ],
          ),
        ),
      );
}

/// What the home shows when its forms could not be read, or no activity is
/// enabled: [text] in the middle of the screen, over the [action] it names.
class HomeMessage extends StatelessWidget {
  const HomeMessage(
      {super.key, required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      _Message(icon: icon, text: text, action: action);
}
