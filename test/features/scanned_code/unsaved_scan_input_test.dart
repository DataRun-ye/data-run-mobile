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

  // Typed entry's boxes (design 1.5), by name: what each opened with, what
  // it holds now, and whether a way out asks. A box left out of what it
  // opened with opened empty.
  group('typed entry: a box whose text is not what it opened with', () {
    const bale = '069733253918768274';
    for (final (name, opened, typed, unsaved) in const [
      ('nothing typed', <String, String>{}, {'bale': '', 'count': ''}, false),
      ('a bale number typed', <String, String>{}, {'bale': '0697'}, true),
      ('a count typed alone', <String, String>{}, {'count': '46'}, true),
      ('a box typed in, then cleared', <String, String>{}, {'gtin': ''}, false),
      ('a space typed', <String, String>{}, {'serial': ' '}, true),
      (
        'a net\'s box typed, the level since changed to the bale\'s',
        <String, String>{},
        {'bale': '', 'count': '', 'gtin': '06973325391877'},
        true
      ),
      (
        'the bale number the camera read, as it opened (R4b)',
        {'bale': bale},
        {'bale': bale, 'count': ''},
        false
      ),
      (
        'the bale number the camera read, and its count typed (R4b)',
        {'bale': bale},
        {'bale': bale, 'count': '46'},
        true
      ),
      (
        'the bale number the camera read, cleared (R4b)',
        {'bale': bale},
        {'bale': '', 'count': ''},
        true
      ),
      (
        'the bale number the camera read, changed (R4b)',
        {'bale': bale},
        {'bale': '069733253918768281', 'count': ''},
        true
      ),
    ]) {
      test('$name: ${unsaved ? 'asks' : 'closes'}', () {
        expect(boxesUnsaved(opened: opened, typed: typed), unsaved);
      });
    }
  });
}
