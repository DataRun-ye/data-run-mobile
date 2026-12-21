import 'dart:math' as math;

import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';

/// A table's pager, the app's own under a [PaginatedDataTable2] whose
/// package pager is hidden: the first and the previous page, the rows shown
/// («21–25 من 300»), the next and the last page, and the rows a page (a
/// choice named by its tooltip; a new size shows the page holding the first
/// row shown). It keeps clear of [startInset] at its start (a screen's
/// docked "+").
///
/// On one line when the widest count of this total fits beside the
/// buttons; else the count on a line of its own above them (a narrow phone,
/// a large text). The widest count decides, so paging never moves the
/// table.
class TablePager extends StatelessWidget {
  const TablePager({
    super.key,
    required this.controller,
    required this.choices,
    this.startInset = 0,
  });

  final PaginatorController controller;

  /// The rows a page offered.
  final List<int> choices;

  /// Room kept at the start, clear of what floats over it.
  final double startInset;

  /// Between the count and the buttons, so «4» and «10» never read as one.
  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (!controller.isAttached) return const SizedBox.shrink();
          final localizations = MaterialLocalizations.of(context);
          final total = controller.rowCount;
          final first = controller.currentRowIndex;
          final perPage = controller.rowsPerPage;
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
          final rowsAPage = PopupMenuButton<int>(
            tooltip: localizations.rowsPerPageTitle,
            initialValue: perPage,
            // The rows shown stay in view: the page, at the new size, that
            // holds the first row shown.
            onSelected: (size) {
              final first = controller.currentRowIndex;
              controller.setRowsPerPage(size);
              controller.goToRow(first ~/ size * size);
            },
            itemBuilder: (context) => [
              for (final choice in choices)
                PopupMenuItem(value: choice, child: Text('$choice')),
            ],
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: kMinInteractiveDimension),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$perPage', style: style),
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
                onPressed: first > 0 ? controller.goToFirstPage : null,
              ),
              IconButton(
                tooltip: localizations.previousPageTooltip,
                icon: const Icon(Icons.chevron_left),
                onPressed: first > 0 ? controller.goToPreviousPage : null,
              ),
              IconButton(
                tooltip: localizations.nextPageTooltip,
                icon: const Icon(Icons.chevron_right),
                onPressed: last < total ? controller.goToNextPage : null,
              ),
              IconButton(
                tooltip: localizations.lastPageTooltip,
                icon: const Icon(Icons.last_page),
                onPressed: last < total ? controller.goToLastPage : null,
              ),
            ],
          );
          return Padding(
            padding: EdgeInsetsDirectional.only(start: startInset, end: 4),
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
              final widestChoice = choices.fold<double>(widthOf('$perPage'),
                  (widest, choice) => math.max(widest, widthOf('$choice')));
              // The menu's number and its arrow, and the four pages.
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
        },
      );
}
