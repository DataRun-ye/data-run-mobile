import 'package:datarunmobile/features/scanned_code/application/typed_count.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/count_field.dart';
import 'support/receipt_form.dart';

/// A count typed for a scan's count field, a typed bale's or an opened
/// bale's, judged by that field's own rules: what the person is told, or
/// nothing when the field takes it. Each row is the type of the count
/// field, the text typed, and the message (null: taken).
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  const askCount = 'اكتب العدد.';
  const atLeastOne = 'يجب أن تكون القيمة أكبر من أو تساوي 1.';

  for (final (type, typed, told) in const [
    ('IntegerPositive', '', askCount),
    ('IntegerPositive', '   ', askCount),
    ('IntegerPositive', '0', atLeastOne),
    ('IntegerPositive', '1', null),
    ('IntegerPositive', '50', null),
    ('IntegerPositive', ' 35 ', null),
    ('IntegerPositive', 'x', 'يرجى إدخال رقم صالح.'),
    ('IntegerZeroOrPositive', '', askCount),
    ('IntegerZeroOrPositive', '0', null),
    ('IntegerZeroOrPositive', '7', null),
  ]) {
    test('$type, «$typed»: ${told ?? 'taken'}', () {
      expect(typedCountProblem(countField(type: type), typed), told);
    });
  }

  // An opened bale's count in the row sheet, judged by its label too: no
  // more than the label's (37), 50 here. A typed bale's label carries none.
  const over50 = 'العدد أكثر مما على الملصق: 50. اكتب 50 أو أقل.';
  final bale =
      (ScannedCodeReader().readStored(baleWith(sscc(1))) as CodeRead).code;
  for (final (typed, told) in const [
    ('49', null),
    ('50', null),
    ('51', over50),
    ('', askCount),
    ('0', atLeastOne),
  ]) {
    test('IntegerPositive, «$typed», a label of 50: ${told ?? 'taken'}', () {
      expect(typedCountProblem(countField(), typed, label: bale), told);
    });
  }

  // A net's label prints no count: a net counts as one, and its message
  // says so. A bale whose label carries 1 keeps the label's message.
  const overOne = 'العدد أكثر من 1: هذا الملصق يُعدّ واحدًا. اكتب 1.';
  final net = (ScannedCodeReader().readStored(netWith('032561AD01')) as CodeRead)
      .code;
  final baleOf1 =
      (ScannedCodeReader().readStored(baleWith(sscc(1), count: 1)) as CodeRead)
          .code;
  for (final (name, label, typed, told) in [
    ('a net', net, '1', null),
    ('a net', net, '2', overOne),
    ('a bale of 1', baleOf1, '2',
        'العدد أكثر مما على الملصق: 1. اكتب 1 أو أقل.'),
  ]) {
    test('IntegerPositive, «$typed», $name: ${told ?? 'taken'}', () {
      expect(typedCountProblem(countField(), typed, label: label), told);
    });
  }
}
