import 'dart:convert';

import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

/// A scanned-code field's `scan`, as data-run-api sends it with the form
/// version (`ScanSettings`, `ScanFills`, `CodeLevel` there). Every GTIN,
/// name and word here is invented.
void main() {
  final reader = ScannedCodeReader();

  NormalizedCode code(String typed) =>
      (reader.readTyped(typed) as CodeRead).code;

  final bale = code('(00)069733253918768274');
  final net = code('(01)06973325391877(21)032561AD7');

  FieldTemplate field(Object? scan) => FieldTemplate.fromJson({
        'id': 'code-field',
        'name': 'code',
        'type': 'ScannedCode',
        if (scan != null) 'scan': scan,
      });

  test('every setting is read', () {
    final scan = field({
      'accepts': ['LOGISTIC_UNIT'],
      'levelLabels': {
        'LOGISTIC_UNIT': {'ar': 'بندل', 'en': 'Bale'},
      },
      'gtins': ['06973325391877'],
      'fills': {'count': 'quantity', 'entryMethod': 'entry'},
      'expectedCount': 'expected',
    }).scan!;

    expect(scan.acceptedLevels, {CodeLevel.logisticUnit});
    expect(scan.levelLabel(CodeLevel.logisticUnit, 'ar'), 'بندل');
    expect(scan.levelLabel(CodeLevel.logisticUnit, 'en'), 'Bale');
    expect(scan.levelLabel(CodeLevel.tradeItem, 'ar'), isNull);
    expect(scan.gtins, ['06973325391877']);
    expect(scan.fills.count, 'quantity');
    expect(scan.fills.entryMethod, 'entry');
    expect(scan.expectedCount, 'expected');
  });

  test('absent: both levels, any product, nothing filled', () {
    final template = field(null);
    expect(template.scan, isNull);
    const none = ScanSettings.none;
    expect(none.acceptedLevels, CodeLevel.values.toSet());
    expect(none.gtins, isNull);
    expect(none.fills.isEmpty, isTrue);
    expect(none.expectedCount, isNull);
    expect(none.problemOf(bale), isNull);
    expect(none.problemOf(net), isNull);
  });

  test('an empty object reads as no settings', () {
    final scan = field(<String, Object?>{}).scan!;
    expect(scan.acceptedLevels, CodeLevel.values.toSet());
    expect(scan.gtins, isNull);
    expect(scan.fills.isEmpty, isTrue);
  });

  test('a key this app does not know is ignored, the others read', () {
    final scan = field({
      'unique': {'scope': 'ACTIVITY'},
      'accepts': ['TRADE_ITEM'],
      'fills': {'count': 'quantity', 'batch': 'lot'},
    }).scan!;
    expect(scan.acceptedLevels, {CodeLevel.tradeItem});
    expect(scan.fills.count, 'quantity');
    expect(scan.toJson().containsKey('unique'), isFalse);
  });

  test('values of another type read as absent, never thrown', () {
    for (final scan in [
      'LOGISTIC_UNIT',
      42,
      ['TRADE_ITEM'],
    ]) {
      expect(field(scan).scan, isNull, reason: '$scan');
    }
    final mixed = field({
      'accepts': 'LOGISTIC_UNIT',
      'levelLabels': ['بندل'],
      'gtins': [6973325391877, '06973325391877'],
      'fills': {'count': 3, 'entryMethod': ' '},
      'expectedCount': ' ',
    }).scan!;
    expect(mixed.acceptedLevels, CodeLevel.values.toSet());
    expect(mixed.levelLabels, isEmpty);
    expect(mixed.gtins, ['06973325391877']);
    expect(mixed.fills.isEmpty, isTrue);
    expect(mixed.expectedCount, isNull);
    expect(field({'expectedCount': 12}).scan!.expectedCount, isNull);
  });

  group('accepts', () {
    test('an empty list accepts both, as the server reads it', () {
      final scan = field({'accepts': <String>[]}).scan!;
      expect(scan.acceptedLevels, CodeLevel.values.toSet());
    });

    test('an unknown name beside a known one: the known level only', () {
      final scan = field({
        'accepts': ['TRADE_ITEM', 'CLASS_CODE'],
      }).scan!;
      expect(scan.acceptedLevels, {CodeLevel.tradeItem});
      expect(scan.problemOf(net), isNull);
      expect(scan.problemOf(bale)?.reason, CodeProblemReason.levelNotAccepted);
    });

    test(
        'only unknown names accept no level known here: every code is '
        'refused, never both accepted', () {
      final scan = field({
        'accepts': ['CLASS_CODE'],
      }).scan!;
      expect(scan.acceptedLevels, isEmpty);
      expect(scan.problemOf(bale)?.reason, CodeProblemReason.levelNotAccepted);
      expect(scan.problemOf(bale)?.ai, '00');
      expect(scan.problemOf(net)?.reason, CodeProblemReason.levelNotAccepted);
      expect(scan.problemOf(net)?.ai, '01');
    });
  });

  test('the field judges a code by its level and its product', () {
    final scan = field({
      'accepts': ['LOGISTIC_UNIT', 'TRADE_ITEM'],
      'gtins': ['06973325391877'],
    }).scan!;
    expect(scan.problemOf(bale), isNull,
        reason: 'an SSCC alone names no product');
    expect(scan.problemOf(net), isNull);
    expect(
      scan.problemOf(code('(01)09506000134352(21)A1'))?.reason,
      CodeProblemReason.productNotAccepted,
    );
    expect(
      scan.problemOf(code('(00)069733253918768274(02)09506000134352(37)50'))
          ?.reason,
      CodeProblemReason.productNotAccepted,
    );
  });

  test('a blank level word is none', () {
    final scan = field({
      'levelLabels': {
        'TRADE_ITEM': {'ar': '  '},
      },
    }).scan!;
    expect(scan.levelLabel(CodeLevel.tradeItem, 'ar'), isNull);
  });

  test('the stored version keeps the settings, as the field reads them', () {
    final sent = {
      'accepts': ['LOGISTIC_UNIT', 'TRADE_ITEM'],
      'levelLabels': {
        'LOGISTIC_UNIT': {'ar': 'بندل'},
        'TRADE_ITEM': {'ar': 'ناموسية', 'en': 'Net'},
      },
      'gtins': ['06973325391877'],
      'fills': {'count': 'quantity', 'entryMethod': 'entry'},
      'expectedCount': 'expected',
    };
    final stored = jsonDecode(jsonEncode(Template.toJsonFactory(field(sent))))
        as Map<String, dynamic>;
    expect(stored['scan'], sent);
    final again = (Template.fromJsonFactory(stored) as FieldTemplate).scan!;
    expect(again.toJson(), sent);

    final without = Template.toJsonFactory(field(null));
    expect(without.containsKey('scan'), isFalse);
  });

  test('the entry method is stored by its name', () {
    expect(EntryMethod.scanned.stableName, 'SCANNED');
    expect(EntryMethod.typed.stableName, 'TYPED');
    expect(EntryMethod.named('TYPED'), EntryMethod.typed);
    expect(EntryMethod.named('typed'), isNull);
    expect(EntryMethod.named(null), isNull);
  });
}
