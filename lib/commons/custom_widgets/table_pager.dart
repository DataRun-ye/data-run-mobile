import 'dart:math' as math;

import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';

/// A table's pager, the app's own under a [PaginatedDataTable2] whose
/// package pager is hidden: «1 إلى 10 من إجمالي 24», the rows a page (a
/// choice named by its tooltip), and the previous and next pages. The text
/// takes what the buttons leave, on two lines at most; it keeps clear of
/// [startInset] at the footer's start (a screen's docked "+").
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
          final style = Theme.of(context).textTheme.bodySmall;
          return Padding(
            padding: EdgeInsetsDirectional.only(start: startInset, end: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    localizations.pageRowsInfoTitle(
                        total == 0 ? 0 : first + 1, last, total, false),
                    style: style,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
                // Apart from the count, so «4» and «10» never read as one.
                const SizedBox(width: 16),
                PopupMenuButton<int>(
                  tooltip: localizations.rowsPerPageTitle,
                  initialValue: perPage,
                  onSelected: controller.setRowsPerPage,
                  itemBuilder: (context) => [
                    for (final choice in choices)
                      PopupMenuItem(value: choice, child: Text('$choice')),
                  ],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        minHeight: kMinInteractiveDimension),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$perPage', style: style),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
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
              ],
            ),
          );
        },
      );
}
