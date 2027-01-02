import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/stored_code_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

import 'support/itn_labels.dart';

/// A stored scanned code the upload would refuse is a field error, so the
/// record cannot be made final until it is mended: a raw scan an app up to
/// 6.1.x stored, or a code the field does not accept. The value is kept as
/// stored. Every code here is invented.
void main() {
  FieldTemplate field({Object? scan}) => FieldTemplate.fromJson({
        'id': 'code-field',
        'name': 'code',
        'type': 'ScannedCode',
        if (scan != null) 'scan': scan,
      });

  FormControl<String> control(FieldTemplate template, String? value) =>
      FormControl<String>(
        value: value,
        validators: FieldValidators.getValidators(template),
      );

  test('a raw scan an app up to 6.1.x stored is refused, and kept as stored',
      () {
    for (final raw in [baleNumberStrip, netSymbol, '00069733253918768274']) {
      final stored = control(field(), raw);
      expect(stored.hasError(StoredCodeValidator.errorKey), isTrue,
          reason: raw);
      expect(stored.value, raw, reason: 'the value is never rewritten');
    }
  });

  test('a normalized code the field accepts is no error', () {
    expect(control(field(), baleCode).errors, isEmpty);
    expect(control(field(), netCode).errors, isEmpty);
  });

  test('a code of a level or a product the field does not accept is refused',
      () {
    final balesOnly = field(scan: {
      'accepts': ['LOGISTIC_UNIT'],
    });
    expect(control(balesOnly, netCode).hasError(StoredCodeValidator.errorKey),
        isTrue);
    expect(control(balesOnly, baleCode).errors, isEmpty);

    final otherProduct = field(scan: {
      'gtins': ['06973325391884'],
    });
    expect(
        control(otherProduct, netCode).hasError(StoredCodeValidator.errorKey),
        isTrue);
  });

  test(
      'a code the field held when the form opened a record the server holds '
      'is not judged, as the upload does not judge it; another is', () {
    FormControl<String> held(String value) => FormControl<String>(
          value: value,
          validators: [
            StoredCodeValidator(field().scan, sent: {baleNumberStrip}),
          ],
        );
    expect(held(baleNumberStrip).errors, isEmpty);
    expect(held(netSymbol).hasError(StoredCodeValidator.errorKey), isTrue);
  });

  test('an empty field is no error of this kind', () {
    expect(control(field(), null).errors, isEmpty);
    expect(control(field(), '').errors, isEmpty);
  });

  test('a phone whose reader cannot load judges nothing: the upload checks',
      () {
    final unavailable = FormControl<String>(
      value: baleNumberStrip,
      validators: [
        StoredCodeValidator(
          field().scan,
          reader: ScannedCodeReader.failingToLoad(StateError('no library')),
        ),
      ],
    );
    expect(unavailable.errors, isEmpty);
  });
}
