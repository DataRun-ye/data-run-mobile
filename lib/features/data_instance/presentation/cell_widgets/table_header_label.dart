import 'package:flutter/material.dart';

class TableHeaderLabel extends StatelessWidget {
  const TableHeaderLabel({super.key, required this.label, this.maxLines});

  final String label;

  /// Wraps on up to this many lines, centred, before it is cut; one line,
  /// as the table's header sets it, when null.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final maxLines = this.maxLines;
    return Center(
      child: maxLines == null
          ? Text(
              label,
              overflow: TextOverflow.ellipsis,
            )
          : Text(
              label,
              maxLines: maxLines,
              softWrap: true,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }
}
