import 'dart:convert';
import 'dart:io';

import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every work status the phone can hold is shown in words, in Arabic and
/// in English: the records table, the summary and the status chips look a
/// status up by its lower-cased name (Intl.message), and a name without a
/// text showed as its raw English key.
void main() {
  for (final language in ['ar', 'en']) {
    test('every work status has a $language text, by its lower-cased name', () {
      final texts =
          jsonDecode(File('lib/l10n/intl_$language.arb').readAsStringSync())
              as Map<String, dynamic>;
      expect([
        for (final status in AssignmentStatus.values)
          if (texts[status.name.toLowerCase()] is! String)
            status.name.toLowerCase(),
      ], isEmpty);
    });
  }

  test('a stored NOT_STARTED, PLANNED or Expired is read as a status', () {
    expect(AssignmentStatus.getType('NOT_STARTED'), AssignmentStatus.PLANNED);
    expect(AssignmentStatus.getType('PLANNED'), AssignmentStatus.PLANNED);
    expect(AssignmentStatus.getType('Expired'), AssignmentStatus.Expired);
  });
}
