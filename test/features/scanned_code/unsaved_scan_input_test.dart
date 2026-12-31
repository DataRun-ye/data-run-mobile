import 'package:datarunmobile/features/scanned_code/application/unsaved_scan_input.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the scan flow's edit surfaces hold that they have not applied, as
/// each decides it: a way out asks first while they hold some, and closes
/// at once while they hold none.
void main() {
  // The row sheet's count box (design T2): each row is the row's count as
  // the record holds it, the text in the box, and whether a way out asks.
  group('the row sheet: a count typed that «حفظ» has not applied', () {
    for (final (stored, typed, unsaved, why) in const [
      (50, '50', false, 'the count as it opened'),
      (50, ' 50 ', false, '«حفظ» reads 50: it would change nothing'),
      (50, '050', false, '«حفظ» reads 50: it would change nothing'),
      (50, '46', true, 'another count'),
      (50, '5', true, 'a count part typed'),
      (50, '0', true, 'a count the field refuses is typed all the same'),
      (50, '', true, 'the count cleared'),
      (50, '   ', true, 'the count cleared, spaces left'),
      (50, 'x', true, 'text that is no number'),
      (null, '', false, 'no count, and nothing typed'),
      (null, '46', true, 'a count typed where there was none'),
      (0, '0', false, 'a stored 0 as it opened'),
      (0, '', true, 'a stored 0 cleared'),
    ]) {
      test('stored $stored, «$typed»: ${unsaved ? 'asks' : 'closes'} ($why)',
          () {
        expect(countUnsaved(stored: stored, typed: typed), unsaved);
      });
    }
  });
}
