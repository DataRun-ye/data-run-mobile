import 'package:datarunmobile/core/util/number_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('exactDecimalText', () {
    test('writes a decimal with every digit it holds, and no trailing .0', () {
      expect(exactDecimalText(2.567), '2.567');
      expect(exactDecimalText(5.0), '5');
      expect(exactDecimalText(0.5), '0.5');
      expect(exactDecimalText(-3.25), '-3.25');
      expect(exactDecimalText(0.0), '0');
      expect(exactDecimalText(-0.0), '-0');
      expect(exactDecimalText(0.1 + 0.2), '0.30000000000000004');
      expect(exactDecimalText(123456789.12345679), '123456789.12345679');
    });

    test('writes out a decimal Dart writes with an exponent', () {
      expect(exactDecimalText(1e-7), '0.0000001');
      expect(exactDecimalText(-1.5e-7), '-0.00000015');
      expect(exactDecimalText(1e21), '1${'0' * 21}');
      expect(exactDecimalText(-1.2345e22), '-12345${'0' * 18}');
      expect(exactDecimalText(1e308), '1${'0' * 308}');
    });

    test('reads back as the same number', () {
      for (final value in [
        2.567, 5.0, 0.1 + 0.2, 1e-7, 1.5e-7, 1e21, 1.2345e22, 5e-324, //
        1.7976931348623157e308, 12345678901234567000.0, -0.000123,
      ]) {
        expect(double.parse(exactDecimalText(value)), value);
      }
    });
  });
}
