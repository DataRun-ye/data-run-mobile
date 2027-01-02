import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

/// Frames as the camera gives them, read into labels (scan-flow design 1.2
/// and 1.3). The symbols are the ITN labels' (the engine spike's inputs):
/// a bale's two GS1-128 strips and a net's DataMatrix. Other codes are
/// invented.
const _gs = '\x1D';
const _baleNumber = ScannedSymbol(Symbology.code128, ']C100069733253918768274');
const _baleContent = ScannedSymbol(
  Symbology.code128,
  ']C1020697332539187711251200' '10YE522545$_gs' '3750',
);
const _otherBaleNumber =
    ScannedSymbol(Symbology.code128, ']C100069733253918768281');
const _net = ScannedSymbol(
  Symbology.dataMatrix,
  '${_gs}0106973325391877' '11251200' '10YE522545$_gs' '21032561AD7',
);
const _plain = ScannedSymbol(Symbology.code128, 'ABC-123');

const _baleCode =
    '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200(37)50';
const _netCode = '(01)06973325391877(10)YE522545(11)251200(21)032561AD7';

void main() {
  final reader = ScannedCodeReader();
  final t0 = DateTime(2026, 12, 29, 9);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  ScanSession session([ScanSettings settings = ScanSettings.none]) =>
      ScanSession(reader: reader, settings: settings);

  String accepted(ScanEvent? event) => switch (event) {
        LabelAccepted(:final code) => code.value,
        _ => throw StateError('not accepted: $event'),
      };

  Refusal refused(ScanEvent? event) => switch (event) {
        LabelRefused(:final refusal) => refusal,
        _ => throw StateError('not refused: $event'),
      };

  group('a bale\'s label, one data set on two barcodes', () {
    test('both in the frame: accepted whole', () {
      expect(accepted(session().onFrame([_baleNumber, _baleContent], at(0))),
          _baleCode);
    });

    test('in either order', () {
      expect(accepted(session().onFrame([_baleContent, _baleNumber], at(0))),
          _baleCode);
    });

    test('the content barcode alone: H1, then after 3 s R4', () {
      final scan = session();
      expect(
          scan.onFrame([_baleContent], at(0)),
          isA<LabelHint>()
              .having((h) => h.hint, 'hint', ScanHint.bothBarcodes));
      expect(scan.onFrame([_baleContent], at(2900)), isA<LabelHint>());
      final r4 = scan.onFrame([_baleContent], at(3000));
      expect(refused(r4), Refusal.baleNumberMissing);
      expect((r4 as LabelRefused).signalled, isFalse,
          reason: 'an incomplete label plays no sound');
    });

    test('the number alone: H1, then after 3 s R4b, with the number read', () {
      final scan = session();
      expect(scan.onFrame([_baleNumber], at(0)), isA<LabelHint>());
      final r4b = scan.onFrame([_baleNumber], at(3100)) as LabelRefused;
      expect(r4b.refusal, Refusal.countMissing);
      expect(r4b.baleNumber?.value, '(00)069733253918768274');
    });

    test('the other barcode coming within 3 s completes the label', () {
      final scan = session();
      scan.onFrame([_baleContent], at(0));
      expect(accepted(scan.onFrame([_baleContent, _baleNumber], at(1500))),
          _baleCode);
    });

    test('a barcode that left and came back starts its 3 s again', () {
      final scan = session();
      scan.onFrame([_baleContent], at(0));
      expect(scan.onTick(at(1200)), isA<FrameCleared>());
      expect(scan.onFrame([_baleContent], at(2500)), isA<LabelHint>());
      expect(scan.onFrame([_baleContent], at(5000)), isA<LabelHint>());
      expect(refused(scan.onFrame([_baleContent], at(5600))),
          Refusal.baleNumberMissing);
    });

    test('two bale numbers in the frame: H2', () {
      expect(
        session().onFrame([_baleNumber, _otherBaleNumber, _baleContent], at(0)),
        isA<LabelHint>()
            .having((h) => h.hint, 'hint', ScanHint.moreThanOneLabel),
      );
    });
  });

  group('a net\'s label', () {
    test('accepted alone', () {
      expect(accepted(session().onFrame([_net], at(0))), _netCode);
    });

    test('beside a bale number: more than one label', () {
      expect(session().onFrame([_net, _baleNumber], at(0)), isA<LabelHint>());
    });
  });

  group('refusals', () {
    test('R1: a product the field does not list', () {
      final scan = session(const ScanSettings(gtins: ['09506000134352']));
      expect(refused(scan.onFrame([_net], at(0))), Refusal.otherProduct);
      expect(
        refused(session(const ScanSettings(gtins: ['09506000134352']))
            .onFrame([_baleNumber, _baleContent], at(0))),
        Refusal.otherProduct,
      );
    });

    test('R2a: a level the field does not accept', () {
      final scan = session(const ScanSettings(accepts: ['LOGISTIC_UNIT']));
      final event = scan.onFrame([_net], at(0)) as LabelRefused;
      expect(event.refusal, Refusal.notALabel);
      expect(event.problem?.reason, CodeProblemReason.levelNotAccepted);
    });

    test('R2: a GTIN without a serial names no single thing', () {
      expect(
        refused(session().onFrame(
          const [ScannedSymbol(Symbology.code128, ']C10106973325391877')],
          at(0),
        )),
        Refusal.notALabel,
      );
    });

    test('R2: a barcode without GS1 data, alone for 2 s', () {
      final scan = session();
      expect(scan.onFrame([_plain], at(0)), isNull);
      expect(scan.onFrame([_plain], at(1900)), isNull);
      expect(refused(scan.onFrame([_plain], at(2000))), Refusal.notALabel);
    });

    test('R3: a check digit failed', () {
      expect(
        refused(session().onFrame(
          [
            ScannedSymbol(Symbology.dataMatrix,
                _net.rawValue.replaceFirst('391877', '391878')),
          ],
          at(0),
        )),
        Refusal.unreadable,
      );
    });

    test('R3: a bale number with a wrong check digit beside its content', () {
      expect(
        refused(session().onFrame(
          [
            ScannedSymbol(Symbology.code128,
                _baleNumber.rawValue.replaceFirst('8274', '8275')),
            _baleContent,
          ],
          at(0),
        )),
        Refusal.unreadable,
      );
    });

    test('R5: GS1 data cut short', () {
      expect(
        refused(session().onFrame(
          const [ScannedSymbol(Symbology.code128, ']C101069733')],
          at(0),
        )),
        Refusal.unreadable,
      );
    });

    test('R6: a duplicate in the open record names its row', () {
      final scan = session()
        ..duplicateRow =
            (code) => code.identity == '(00)069733253918768274' ? 3 : null;
      final event =
          scan.onFrame([_baleNumber, _baleContent], at(0)) as LabelRefused;
      expect((event.refusal, event.row), (Refusal.duplicate, 3));
      expect(accepted(scan.onFrame([_net], at(100))), _netCode);
    });

    test('one code\'s message repeats at most once every 5 s in view', () {
      final scan = session(const ScanSettings(gtins: ['09506000134352']));
      expect(refused(scan.onFrame([_net], at(0))), Refusal.otherProduct);
      expect(scan.onFrame([_net], at(250)), isNull);
      expect(scan.onFrame([_net], at(4900)), isNull);
      expect(refused(scan.onFrame([_net], at(5000))), Refusal.otherProduct);
    });

    test('a different code is told at once', () {
      final scan = session(const ScanSettings(gtins: ['09506000134352']));
      expect(refused(scan.onFrame([_net], at(0))), Refusal.otherProduct);
      expect(refused(scan.onFrame([_baleNumber, _baleContent], at(300))),
          Refusal.otherProduct);
    });
  });

  group('a code just accepted', () {
    test('is ignored while it stays in the frame', () {
      final scan = session();
      expect(accepted(scan.onFrame([_net], at(0))), _netCode);
      for (var ms = 250; ms < 10000; ms += 250) {
        expect(scan.onFrame([_net], at(ms)), isNull, reason: '$ms ms');
      }
    });

    test('and for 3 s after it leaves; then it reads again', () {
      final scan = session();
      expect(accepted(scan.onFrame([_net], at(0))), _netCode);
      expect(scan.onFrame([_net], at(2900)), isNull);
      expect(accepted(scan.onFrame([_net], at(6000))), _netCode);
    });

    test('another label reads at once', () {
      final scan = session();
      accepted(scan.onFrame([_net], at(0)));
      expect(accepted(scan.onFrame([_baleNumber, _baleContent], at(400))),
          _baleCode);
    });

    test(
        'a bale: its number alone, as the camera moves off it, is the bale '
        'just accepted, as long as it stays: no hint, no refusal, no second '
        'accept', () {
      final scan = session();
      expect(accepted(scan.onFrame([_baleNumber, _baleContent], at(0))),
          _baleCode);
      for (var ms = 250; ms <= 4000; ms += 250) {
        expect(scan.onFrame([_baleNumber], at(ms)), isNull,
            reason: 'at $ms ms');
      }
      expect(scan.onFrame([_baleNumber, _baleContent], at(4250)), isNull,
          reason: 'still in view: still the bale just accepted');
    });

    test(
        'a bale: its content barcode alone is the bale just accepted for 3 s '
        'after the bale was last seen, never longer: every bale of a batch '
        'carries the same one', () {
      final scan = session();
      expect(accepted(scan.onFrame([_baleNumber, _baleContent], at(0))),
          _baleCode);
      for (var ms = 250; ms < 3000; ms += 250) {
        expect(scan.onFrame([_baleContent], at(ms)), isNull,
            reason: 'at $ms ms');
      }
      expect(
          scan.onFrame([_baleContent], at(3000)),
          isA<LabelHint>()
              .having((h) => h.hint, 'hint', ScanHint.bothBarcodes));

      // Its number back beside it then reads the bale again: in a screen
      // that keeps scanning, the open record's check refuses it (R6).
      scan.duplicateRow = (code) => code.value == _baleCode ? 1 : null;
      expect(refused(scan.onFrame([_baleNumber, _baleContent], at(3250))),
          Refusal.duplicate);
    });

    test(
        'the next bale of the same batch, its number unread: H1 once the 3 s '
        'since the last bale was seen are over, then R4 with its typed entry',
        () {
      final scan = session();
      accepted(scan.onFrame([_baleNumber, _baleContent], at(0)));
      final events = <(int, ScanEvent)>[];
      // The camera on the next bale from 1 s; its number strip never reads,
      // and its content strip is the same as the last bale's.
      for (var ms = 1000; ms <= 15000; ms += 250) {
        if (scan.onFrame([_baleContent], at(ms)) case final event?) {
          events.add((ms, event));
        }
      }
      expect(events.first.$1, 3000);
      expect(
          events.first.$2,
          isA<LabelHint>()
              .having((h) => h.hint, 'hint', ScanHint.bothBarcodes));
      final refusal = events.firstWhere((e) => e.$2 is LabelRefused,
          orElse: () => (0, const FrameCleared()));
      expect(refusal.$1, 6000);
      expect(refused(refusal.$2), Refusal.baleNumberMissing);
    });

    test('a bale: its number alone beside a misread of its content strip', () {
      final scan = session();
      accepted(scan.onFrame([_baleNumber, _baleContent], at(0)));
      expect(
          scan.onFrame([
            _baleNumber,
            const ScannedSymbol(Symbology.code128, ']C10206973325391876'),
          ], at(250)),
          isNull);
    });

    test(
        'a bale\'s barcode alone 3 s after the bale left is told again: H1, '
        'then R4b', () {
      final scan = session();
      accepted(scan.onFrame([_baleNumber, _baleContent], at(0)));
      expect(
          scan.onFrame([_baleNumber], at(3000)),
          isA<LabelHint>()
              .having((h) => h.hint, 'hint', ScanHint.bothBarcodes));
      expect(
          refused(scan.onFrame([_baleNumber], at(6000))), Refusal.countMissing);
    });

    test('another bale\'s barcode alone is told at once', () {
      final scan = session();
      accepted(scan.onFrame([_baleNumber, _baleContent], at(0)));
      expect(
          scan.onFrame([_otherBaleNumber], at(250)),
          isA<LabelHint>()
              .having((h) => h.hint, 'hint', ScanHint.bothBarcodes));
      final otherContent = ScannedSymbol(
        Symbology.code128,
        ']C1020697332539187711251200' '10YE522545$_gs' '3740',
      );
      final scanAgain = session();
      accepted(scanAgain.onFrame([_baleNumber, _baleContent], at(0)));
      expect(scanAgain.onFrame([otherContent], at(250)),
          isA<LabelHint>().having((h) => h.hint, 'hint', ScanHint.bothBarcodes),
          reason: 'a count the bale just accepted does not hold');
    });
  });

  test('a hint clears once its labels have left the frame', () {
    final scan = session();
    scan.onFrame([_baleNumber], at(0));
    expect(scan.onTick(at(500)), isNull);
    expect(scan.onTick(at(1000)), isA<FrameCleared>());
    expect(scan.onTick(at(1500)), isNull);
  });

  test('the reader unavailable is told, never thrown', () {
    final scan = ScanSession(
      reader: ScannedCodeReader.failingToLoad(ArgumentError('no library')),
      settings: ScanSettings.none,
    );
    expect(scan.onFrame([_net], at(0)), isA<ReaderUnavailable>());
  });

  test(
      'which half of a bale\'s label a symbol is, for the frame to take '
      'its other half from outside it', () {
    final scan = session();
    for (final (what, symbol, half) in [
      ('the number', _baleNumber, BaleHalf.number),
      ('the content', _baleContent, BaleHalf.content),
      ('another bale\'s number', _otherBaleNumber, BaleHalf.number),
      (
        'a whole bale in one barcode',
        const ScannedSymbol(
            Symbology.code128,
            ']C100069733253918768274'
            '0206973325391877'
            '11251200'
            '10YE522545$_gs'
            '3750'),
        null
      ),
      ('a net', _net, null),
      ('a barcode without GS1 data', _plain, null),
      (
        'a number with a wrong check digit',
        ScannedSymbol(Symbology.code128,
            _baleNumber.rawValue.replaceFirst('8274', '8275')),
        null
      ),
    ]) {
      expect(scan.halfOf(symbol), half, reason: what);
    }
  });

  test('each problem makes the refusal the design gives it', () {
    for (final (reason, refusal) in [
      (CodeProblemReason.productNotAccepted, Refusal.otherProduct),
      (CodeProblemReason.levelNotAccepted, Refusal.notALabel),
      (CodeProblemReason.noInstance, Refusal.notALabel),
      (CodeProblemReason.unknownAi, Refusal.notALabel),
      (CodeProblemReason.checkDigit, Refusal.unreadable),
      (CodeProblemReason.badLength, Refusal.unreadable),
      (CodeProblemReason.notElementStrings, Refusal.unreadable),
    ]) {
      expect(ScanSession.refusalOf(CodeProblem(reason)), refusal,
          reason: '$reason');
    }
  });
}
