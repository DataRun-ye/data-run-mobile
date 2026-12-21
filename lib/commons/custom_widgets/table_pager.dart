import 'dart:math' as math;

import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// A table's pager, the app's own under a [PaginatedDataTable2] whose
/// package pager is hidden: the first and the previous page, the rows shown
/// («21–25 من 300»), the next and the last page, and the rows a page (a
/// choice that says what it counts, «25 صفًا ▾»; a new size shows the page
/// holding the first row shown). It keeps clear of [startInset] at its start (a screen's
/// docked "+") and [endInset] at its end (a floating one).
///
/// On one line when the widest count of this total fits beside the
/// buttons; else the count on a line of its own above them (a narrow phone,
/// a large text). The widest count decides, so paging never moves the
/// table. A table that pages itself (the summary) shows the same pager
/// through [TablePagerView].
class TablePager extends StatelessWidget {
  const TablePager({
    super.key,
    required this.controller,
    required this.choices,
    this.startInset = 0,
    this.endInset = 0,
  });

  final PaginatorController controller;

  /// The rows a page offered.
  final List<int> choices;

  /// Room kept at the start, clear of what floats over it.
  final double startInset;

  /// Room kept at the end, clear of what floats over it.
  final double endInset;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (!controller.isAttached) return const SizedBox.shrink();
          return TablePagerView(
            first: controller.currentRowIndex,
            perPage: controller.rowsPerPage,
            total: controller.rowCount,
            choices: choices,
            startInset: startInset,
            endInset: endInset,
            onFirst: controller.goToFirstPage,
            onPrevious: controller.goToPreviousPage,
            onNext: controller.goToNextPage,
            onLast: controller.goToLastPage,
            // The rows shown stay in view: the page, at the new size, that
            // holds the first row shown.
            onRowsPerPage: (size) {
              final first = controller.currentRowIndex;
              controller.setRowsPerPage(size);
              controller.goToRow(first ~/ size * size);
            },
          );
        },
      );
}

/// The app's one pager as drawn ([TablePager]), for rows [first] + 1 to
/// [first] + [perPage] of [total], whoever pages them: each button does its
/// callback, off where it would not move.
class TablePagerView extends StatelessWidget {
  const TablePagerView({
    super.key,
    required this.first,
    required this.perPage,
    required this.total,
    required this.choices,
    required this.onFirst,
    required this.onPrevious,
    required this.onNext,
    required this.onLast,
    required this.onRowsPerPage,
    this.startInset = 0,
    this.endInset = 0,
  });

  /// The index of the first row shown.
  final int first;
  final int perPage;
  final int total;

  /// The rows a page offered.
  final List<int> choices;
  final VoidCallback onFirst;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onLast;

  /// A new number of rows a page: the page that holds the first row shown
  /// is the one to show.
  final ValueChanged<int> onRowsPerPage;

  final double startInset;
  final double endInset;

  /// Between the count and the buttons, so «4» and «10» never read as one.
  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final last = math.min(first + perPage, total);
    final style = DefaultTextStyle.of(context)
        .style
        .merge(Theme.of(context).textTheme.bodySmall);
    final count = Text(
      localizations.pageRowsInfoTitle(
          total == 0 ? 0 : first + 1, last, total, false),
      style: style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
    );
    // Rows a page in words («25 صفًا»), not a bare number: the control and
    // its choices say what they count.
    String rows(int count) => S.of(context).rowsAPage(count);
    final rowsAPage = PopupMenuButton<int>(
      tooltip: localizations.rowsPerPageTitle,
      initialValue: perPage,
      onSelected: onRowsPerPage,
      itemBuilder: (context) => [
        for (final choice in choices)
          PopupMenuItem(value: choice, child: Text(rows(choice))),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(rows(perPage), style: style),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
    final pages = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: localizations.firstPageTooltip,
          icon: const Icon(Icons.first_page),
          onPressed: first > 0 ? onFirst : null,
        ),
        IconButton(
          tooltip: localizations.previousPageTooltip,
          icon: const Icon(Icons.chevron_left),
          onPressed: first > 0 ? onPrevious : null,
        ),
        IconButton(
          tooltip: localizations.nextPageTooltip,
          icon: const Icon(Icons.chevron_right),
          onPressed: last < total ? onNext : null,
        ),
        IconButton(
          tooltip: localizations.lastPageTooltip,
          icon: const Icon(Icons.last_page),
          onPressed: last < total ? onLast : null,
        ),
      ],
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(
          start: startInset, end: math.max(4, endInset)),
      child: LayoutBuilder(builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final direction = Directionality.of(context);
        double widthOf(String text) => (TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: direction,
              textScaler: scaler,
              maxLines: 1,
            )..layout())
                .width;
        final button = kMinInteractiveDimension +
            Theme.of(context).visualDensity.baseSizeAdjustment.dx;
        final widestChoice = choices.fold<double>(widthOf(rows(perPage)),
            (widest, choice) => math.max(widest, widthOf(rows(choice))));
        // The menu's rows and its arrow, and the four pages.
        final buttons = widestChoice + 24 + 4 * button;
        final widestCount = widthOf(
            localizations.pageRowsInfoTitle(total, total, total, false));
        if (widestCount + _gap + buttons <= constraints.maxWidth) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(child: count),
              const SizedBox(width: _gap),
              rowsAPage,
              pages,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: count,
            ),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [rowsAPage, pages],
            ),
          ],
        );
      }),
    );
  }
}
