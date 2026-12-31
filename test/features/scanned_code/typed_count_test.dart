import 'package:datarunmobile/features/scanned_code/application/typed_count.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/count_field.dart';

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
}
