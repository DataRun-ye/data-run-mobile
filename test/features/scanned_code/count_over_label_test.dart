import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/itn_labels.dart';
import 'support/receipt_form.dart';

/// The bound of a row's count by its code (scan-flow design 2.2): the count
/// its label gives the row, a bale's `(37)` or a net's 1, when the count is
/// over it, else nothing. Each row is what the case is, the code as stored
/// (null: none), the count (null: none), and the label's count it is over
/// (null: in bounds, or nothing bounds it). Every code here is invented.
void main() {
  final bale = baleWith(sscc(1));
  final net = netWith('032561AD01');
  for (final (name, stored, count, over) in [
    ('a bale of 50 at 49, opened', bale, 49, null),
    ('a bale of 50 at 50, its label\'s count', bale, 50, null),
    ('a bale of 50 at 51', bale, 51, 50),
    ('a bale of 50 at 5000', bale, 5000, 50),
    ('a bale of 1 at 2', baleWith(sscc(1), count: 1), 2, 1),
    (
      'a bale whose (37) is printed 050, at 51',
      '(00)${sscc(1)}(02)$itnGtin(37)050',
      51,
      50,
    ),
    ('a bale of 0 at 1', baleWith(sscc(1), count: 0), 1, 0),
    ('a bale of 50, no count', bale, null, null),
    (
      'a bale typed as its number alone, no (37), at 60',
      '(00)${sscc(1)}',
      60,
      null
    ),
    ('a net at 0', net, 0, null),
    ('a net at 1, its one', net, 1, null),
    ('a net at 2', net, 2, 1),
    ('a net, no count', net, null, null),
    (
      'a class code, (01) with no (21), at 2: it names a kind, no one thing',
      '(01)$itnGtin(10)YE522545(11)251200',
      2,
      null
    ),
    ('no code, at 60', null, 60, null),
  ]) {
    test('$name: ${over == null ? 'in bounds' : 'over $over'}', () {
      expect(countOverLabel(stored == null ? null : code(stored), count), over);
    });
  }

  // A count the rule could not read never reaches it: the reader refuses a
  // (37) that is not a whole number, as GS1's syntax does.
  test('a (37) that is not a number is no code', () {
    expect(ScannedCodeReader().readStored('(00)${sscc(1)}(02)$itnGtin(37)5A'),
        isA<CodeRefused>());
  });

  // Nor does a net whose code also carries a (37): GS1's syntax has (37)
  // only with (00), and (01) never with it.
  test('a net with a (37) is no code', () {
    expect(
        ScannedCodeReader()
            .readStored('(01)$itnGtin(21)032561AD01(37)2'),
        isA<CodeRefused>());
  });
}

/// [value], a code as stored, read.
NormalizedCode code(String value) =>
    (ScannedCodeReader().readStored(value) as CodeRead).code;
