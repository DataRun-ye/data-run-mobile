import 'dart:async';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/reload_when_shown.dart';
import 'package:datarunmobile/core/sync_manager/sync_manager.dart';
import 'package:datarunmobile/data/teams.provider.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:datarunmobile/features/assignment/application/assignment_filter.provider.dart';
import 'package:datarunmobile/features/assignment/application/assignment_model.provider.dart';
import 'package:datarunmobile/features/assignment/presentation/assignment_card_view/assignments_card_view.dart';
import 'package:datarunmobile/features/assignment/presentation/assignments_table/assignment_table_view.dart';
import 'package:datarunmobile/features/assignment_detail/presentation/assignment_detail_page.dart';
import 'package:datarunmobile/features/form_summary/presentation/summary_form_chooser.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';

class AssignmentScreen extends HookConsumerWidget {
  const AssignmentScreen({
    super.key,
    required this.activityId,
  });

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    // The search shares the app bar with two icons; it narrows on a phone
    // narrower than 360 dp so that the bar still fits.
    final searchWidth = (MediaQuery.sizeOf(context).width - 56 - 2 * 48 - 8)
        .clamp(120.0, 200.0);
    final focusNode = useFocusNode();
    final InputDecoration effectiveDecoration = InputDecoration(
      hintText: S.of(context).search,
      prefixIcon: const Icon(Icons.search),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
      ),
      constraints: BoxConstraints(maxWidth: searchWidth, maxHeight: 40),
      suffixIcon: ref
              .watch(filterQueryProvider.select((value) => value.searchQuery))
              .isNotEmpty
          ? IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                controller.text = '';
                ref.read(filterQueryProvider.notifier).updateSearchQuery('');
                focusNode.unfocus();
              })
          : null,
    ).applyDefaults(Theme.of(context).inputDecorationTheme);

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextFormField(
            focusNode: focusNode,
            controller: controller,
            inputFormatters: const [LatinDigitsInputFormatter()],
            decoration: effectiveDecoration,
            onChanged: (searchQuery) {
              ref.read(filterQueryProvider.notifier).updateSearchQuery(
                    searchQuery,
                  );
            },
          ),
          IconButton(
            tooltip: S.of(context).summaryOfRecords,
            icon: const Icon(Icons.summarize_outlined),
            onPressed: () => openFormSummary(context, activityId),
          ),
          IconButton(
            tooltip: S.of(context).toggleBetweenListAndCardView,
            icon: Icon(ref.watch(
                    filterQueryProvider.select((value) => value.isCardView))
                ? Icons.view_list
                : Icons.view_module),
            onPressed: () {
              ref.read(filterQueryProvider.notifier).toggleCardTableView(
                  !ref.watch(
                      filterQueryProvider.select((value) => value.isCardView)));
            },
          ),
        ],
      ),
      body: _ReadAgainAfterSync(
        activityId: activityId,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ref.watch(
                        filterQueryProvider.select((value) => value.isCardView))
                    ? AssignmentsCardView(
                        key: const ValueKey('cardView'),
                        activityId: activityId,
                        onViewDetails: (assignment) =>
                            _navigateToDetails(context, assignment),
                      )
                    : AssignmentTableView(
                        key: const ValueKey('tableView'),
                        activityId: activityId,
                        onViewDetails: (assignment) =>
                            _navigateToDetails(context, assignment),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToDetails(BuildContext context, AssignmentModel assignment) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AssignmentDetailPage(
          assignment: assignment,
        ),
      ),
    );
  }
}

/// Reads the activity's places again after each sync run that stored
/// anything ([SyncManager.configurationChanged]), once the list shows: a
/// place disabled goes, a new one comes. The table keeps its page.
class _ReadAgainAfterSync extends ConsumerStatefulWidget {
  const _ReadAgainAfterSync({required this.activityId, required this.child});

  final String activityId;
  final Widget child;

  @override
  ConsumerState<_ReadAgainAfterSync> createState() =>
      _ReadAgainAfterSyncState();
}

class _ReadAgainAfterSyncState extends ConsumerState<_ReadAgainAfterSync>
    with ReloadWhenShown {
  StreamSubscription<void>? _configuration;

  @override
  void initState() {
    super.initState();
    _configuration = appLocator<SyncManager>()
        .configurationChanged
        .listen((_) => reloadWhenShown(_readAgain));
  }

  void _readAgain() {
    if (!mounted) return;
    ref
      ..invalidate(assignmentsProvider(widget.activityId))
      ..invalidate(teamsProvider);
  }

  @override
  void dispose() {
    _configuration?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
