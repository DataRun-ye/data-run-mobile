import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/status_icon.dart';
import 'package:flutter/material.dart';

/// A record's state in the records table, as the page read it: the page
/// reloads after every write, so the cell needs no statement of its own. A
/// deleted record shows no state.
class StatusCell extends StatelessWidget {
  const StatusCell({
    super.key,
    required this.syncStatus,
    this.deleted = false,
    this.onTap,
  });

  final InstanceSyncStatus syncStatus;
  final bool deleted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext c) => Center(
      child: GestureDetector(
          onTap: onTap,
          child: deleted
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(left: 8.0, right: 2.0),
                  child: StatusIcon(syncState: syncStatus),
                )));
}
