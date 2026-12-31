// A code against its field's settings, as an upload checks it.
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

const _gs = '\x1D';

void main() {
  final reader = ScannedCodeReader();

  NormalizedCode typed(String text) => switch (reader.readTyped(text)) {
        CodeRead(:final code) => code,
        final reading => throw StateError('not read: $reading'),
      };

  final net = typed('(01)06973325391877(10)YE522545(11)251200(21)032561AD7');
  final bale = typed(
    '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200(37)50',
  );
  final sscc = typed('(00)069733253918768274');

  test('a field without settings takes a net, a bale and an SSCC alone', () {
    expect(ScannedCodeCheck.problemOf(net), isNull);
    expect(ScannedCodeCheck.problemOf(bale), isNull);
    expect(ScannedCodeCheck.problemOf(sscc), isNull);
  });

  test('no accepted levels means both', () {
    expect(ScannedCodeCheck.problemOf(net, accepts: {}), isNull);
    expect(ScannedCodeCheck.problemOf(bale, accepts: {}), isNull);
  });

  test('a level the field does not accept', () {
    expect(
      ScannedCodeCheck.problemOf(
        net,
        accepts: {CodeLevel.logisticUnit},
      )?.reason,
      CodeProblemReason.levelNotAccepted,
    );
    expect(
      ScannedCodeCheck.problemOf(bale, accepts: {CodeLevel.tradeItem})?.reason,
      CodeProblemReason.levelNotAccepted,
    );
  });

  test('gtins judge the GTIN of (01) or (02), never an SSCC alone', () {
    const other = {'06291041500213'};
    expect(
      ScannedCodeCheck.problemOf(net, gtins: other)?.reason,
      CodeProblemReason.productNotAccepted,
    );
    expect(
      ScannedCodeCheck.problemOf(bale, gtins: other)?.reason,
      CodeProblemReason.productNotAccepted,
    );
    expect(ScannedCodeCheck.problemOf(sscc, gtins: other), isNull);
    expect(
      ScannedCodeCheck.problemOf(bale, gtins: {'06973325391877'}),
      isNull,
    );
  });

  test('a GS1-128 net whose separator after (10) was lost is no instance', () {
    // The spike's case: without its GS, (21)'s digits join the batch, which
    // still fits (10)'s 20 characters. No parser sees it; the net then has
    // no serial and names no single thing.
    final reading = reader.readScan(
      const ScannedSymbol(
        Symbology.code128,
        ']C10106973325391877'
        '10YE52254521032561AD7',
      ),
    );
    final code = (reading as CodeRead).code;
    expect(code.data('10'), 'YE52254521032561AD7');
    expect(
      ScannedCodeCheck.problemOf(code)?.reason,
      CodeProblemReason.noInstance,
    );
  });

  test('the same net with its separator is a trade item', () {
    final reading = reader.readScan(
      const ScannedSymbol(
        Symbology.code128,
        ']C10106973325391877'
        '10YE522545$_gs'
        '21032561AD7',
      ),
    );
    final code = (reading as CodeRead).code;
    expect(code.level, CodeLevel.tradeItem);
    expect(ScannedCodeCheck.problemOf(code), isNull);
  });
}
