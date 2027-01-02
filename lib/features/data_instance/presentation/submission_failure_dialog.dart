import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Tells why a record was not sent: its whole message, never cut, and under
/// it, in small text, the server's code for support. Refused records
/// ([refused]) are named as such; a field the refusal names, by the label
/// [fieldLabel] gives.
Future<void> showSubmissionFailure(
  BuildContext context, {
  required bool refused,
  required String? storedFailure,
  FieldLabel? fieldLabel,
}) {
  final message =
      submissionSyncFailureMessage(storedFailure, fieldLabel: fieldLabel);
  final code = submissionFailureCode(storedFailure);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final s = S.of(dialogContext);
      final theme = Theme.of(dialogContext);
      return AlertDialog(
        title: Text(refused ? s.refused : s.syncFailed),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(message),
              if (code != null) ...[
                const SizedBox(height: 8),
                Text(
                  code,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.ok),
          ),
        ],
      );
    },
  );
}
