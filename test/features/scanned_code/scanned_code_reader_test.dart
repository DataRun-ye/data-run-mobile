// The scanned-code reader on this host, with the engine the app ships. The
// codes are the ITN labels' (the engine spike's inputs): a net's DataMatrix,
// and a bale's SSCC strip and content strip, both GS1-128.
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

const _gs = '\x1D';

/// The net's code as ML Kit returns its DataMatrix: FNC1 as a leading GS,
/// the AIs in printed order (01, 11, 10, 21).
const _netDataMatrix = '${_gs}0106973325391877'
    '11251200'
    '10YE522545$_gs'
    '21032561AD7';

const _net = '(01)06973325391877(10)YE522545(11)251200(21)032561AD7';
const _baleLabel =
    '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200(37)50';

/// The bale label's two GS1-128 strips as ML Kit returns them: the SSCC,
/// and the content (GTIN of contents, production date, batch, count).
const _baleSsccStrip = ']C100069733253918768274';
const _baleContentStrip = ']C1020697332539187711251200'
    '10YE522545${_gs}3750';

void main() {
  final reader = ScannedCodeReader();

  NormalizedCode read(CodeReading reading) => switch (reading) {
        CodeRead(:final code) => code,
        _ => throw StateError('not read: $reading'),
      };

  CodeProblemReason refused(CodeReading reading) => switch (reading) {
        CodeRefused(:final problem) => problem.reason,
        _ => throw StateError('not refused: $reading'),
      };

  group('a DataMatrix as ML Kit returns it', () {
    test('reads without its leading GS; the GS inside stays a separator', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix),
        ),
      );
      expect(code.value, _net);
      expect(code.data('10'), 'YE522545');
      expect(code.data('21'), '032561AD7');
    });

    test('reads with a symbology identifier a reader gave', () {
      final code = read(
        reader.readScan(
          ScannedSymbol(
              Symbology.dataMatrix, ']d2${_netDataMatrix.substring(1)}'),
        ),
      );
      expect(code.value, _net);
    });

    test('holding a GS1 Digital Link URI, reads as the same code', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(
            Symbology.dataMatrix,
            'https://id.gs1.org/01/06973325391877/10/YE522545/21/032561AD7'
            '?11=251200',
          ),
        ),
      );
      expect(code.value, _net);
    });

    test('holding text without FNC1 is no GS1 code', () {
      expect(
        refused(
          reader.readScan(
            const ScannedSymbol(Symbology.dataMatrix, 'HELLO-123'),
          ),
        ),
        CodeProblemReason.notElementStrings,
      );
    });

    test('a GS1 code the engine refuses gives its reason', () {
      // The GTIN's check digit 7 made 8.
      final wrong = _netDataMatrix.replaceFirst('391877', '391878');
      final reading = reader.readScan(
        ScannedSymbol(Symbology.dataMatrix, wrong),
      );
      expect(refused(reading), CodeProblemReason.checkDigit);
      expect((reading as CodeRefused).problem.ai, '01');
    });
  });

  group('a Code 128 as ML Kit returns it', () {
    test('reads the bale SSCC strip, given with ]C1', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(Symbology.code128, ']C100069733253918768274'),
        ),
      );
      expect(code.value, '(00)069733253918768274');
      expect(code.level, CodeLevel.logisticUnit);
    });

    test('reads FNC1 given as a leading GS', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(Symbology.code128, '${_gs}00069733253918768274'),
        ),
      );
      expect(code.value, '(00)069733253918768274');
    });

    test('the bale content strip alone needs its SSCC', () {
      final reading = reader.readScan(
        const ScannedSymbol(
          Symbology.code128,
          ']C1020697332539187711251200'
          '10YE522545${_gs}3750',
        ),
      );
      expect(refused(reading), CodeProblemReason.requiredAi);
    });

    test('without FNC1 is no GS1 code', () {
      expect(
        refused(
          reader.readScan(const ScannedSymbol(Symbology.code128, 'ABC-123')),
        ),
        CodeProblemReason.notElementStrings,
      );
    });
  });

  group('a production date with day 00', () {
    test('stays as printed when scanned', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix),
        ),
      );
      expect(code.data('11'), '251200');
      expect(code.value, contains('(11)251200'));
    });

    test('stays as printed when typed', () {
      final code = read(reader.readTyped('(01)06973325391877(11)251200(21)A1'));
      expect(code.data('11'), '251200');
    });
  });

  group('the normalized code is sorted by AI', () {
    test('a scanned and a typed net are the same code', () {
      final scanned = read(
        reader.readScan(
          const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix),
        ),
      );
      final printedOrder = read(
        reader.readTyped(
          '(01)06973325391877(11)251200(10)YE522545(21)032561AD7',
        ),
      );
      final anyOrder = read(
        reader.readTyped(
          '(21)032561AD7(10)YE522545(01)06973325391877(11)251200',
        ),
      );
      expect(scanned, printedOrder);
      expect(anyOrder, printedOrder);
      expect(printedOrder.value, _net);
      expect(printedOrder.elements.map((element) => element.ai), [
        '01',
        '10',
        '11',
        '21',
      ]);
    });

    test('a bale label typed in printed order', () {
      final code = read(
        reader.readTyped(
          '(00)069733253918768274(02)06973325391877(37)50(10)YE522545'
          '(11)251200',
        ),
      );
      expect(code.value, _baleLabel);
      expect(code.product, '06973325391877');
    });

    test('a bracket in data stays escaped', () {
      final code = read(reader.readTyped(r'(21)A1(10)YE\(1(01)06973325391877'));
      expect(code.value, r'(01)06973325391877(10)YE\(1(21)A1');
      expect(code.data('10'), 'YE(1');
    });

    test('an AI repeated with the same data is kept once', () {
      final code = read(
        reader.readScan(
          const ScannedSymbol(
            Symbology.dataMatrix,
            '${_gs}0106973325391877'
            '21A1$_gs'
            '21A1',
          ),
        ),
      );
      expect(code.value, '(01)06973325391877(21)A1');
    });

    test('an AI repeated with other data is refused', () {
      expect(
        refused(reader.readTyped('(01)06973325391877(21)A1(21)A2')),
        CodeProblemReason.repeatedAi,
      );
    });
  });

  group('typed text', () {
    test('around spaces are left out', () {
      expect(
        read(reader.readTyped('  (00)069733253918768274 ')).value,
        '(00)069733253918768274',
      );
    });

    test('the spaces a label prints between and inside its elements are '
        'left out', () {
      expect(
        read(reader.readTyped(
          '(01) 06973325391877 (11) 251200 (10) YE522545 (21) 032561AD7',
        )).value,
        _net,
      );
      expect(
        read(reader.readTyped('(00) 0 6973325 391876827 4')).value,
        '(00)069733253918768274',
      );
    });

    test('empty is no code', () {
      expect(
          refused(reader.readTyped(' ')), CodeProblemReason.notElementStrings);
    });

    test('a reader output typed or pasted is a raw scan', () {
      expect(
        refused(reader.readTyped(']C100069733253918768274')),
        CodeProblemReason.rawScan,
      );
    });

    test('a character outside ASCII is a bad character, counted once', () {
      // Twenty characters, as (21) allows: the engine would count É's two
      // UTF-8 bytes and find it too long.
      expect(
        refused(reader.readTyped('(01)06973325391877(21)ABCDEFGHIJKLMNOPQRSÉ')),
        CodeProblemReason.badCharacter,
      );
    });

    test('a | is a bad character, not a composite separator', () {
      expect(
        refused(reader.readTyped('(01)06973325391877(10)YE|1(21)A1')),
        CodeProblemReason.badCharacter,
      );
    });
  });

  // The engine is given a character it would misread as one it refuses in
  // every AI's data. `#` was such a character for most AIs, but CSET 39,
  // which (8010) uses, allows it, and a Digital Link URI reads it as its
  // fragment's start.
  group('a character the engine would misread is refused wherever it is', () {
    test('stored or typed, in data whose character set allows #', () {
      for (final cpid in [
        '(00)069733253918768274(8010)0697332é',
        // Thirty characters, as (8010) allows: its UTF-8 bytes are more.
        '(00)069733253918768274(8010)0697332ABCDEFGHIJKLMNOPQRSTUVé',
      ]) {
        for (final reading in [
          reader.readStored(cpid),
          reader.readTyped(cpid),
        ]) {
          final problem = (reading as CodeRefused).problem;
          expect((problem.reason, problem.ai),
              (CodeProblemReason.badCharacter, '8010'),
              reason: cpid);
        }
      }
    });

    test('scanned, in data whose character set allows #', () {
      final reading = reader.readScan(ScannedSymbol(
        Symbology.code128,
        ']C10006973325391876827480100697332é',
      ));
      expect(refused(reading), CodeProblemReason.badCharacter);
    });

    test('scanned in a Digital Link URI, never cut at it', () {
      final reading = reader.readScan(ScannedSymbol(
        Symbology.dataMatrix,
        'https://id.gs1.org/01/09520123456788/21/ABé12',
      ));
      expect(reading, isA<CodeRefused>());
    });
  });

  test('an AI of GS1\'s dictionary that no ITN label prints is read, as the '
      'server reads it', () {
    final reading = reader.readScan(
      const ScannedSymbol(
        Symbology.code128,
        ']C10106973325391877'
        '21A1$_gs'
        '240ABC',
      ),
    );
    expect(
        (reading as CodeRead).code.value, '(01)06973325391877(21)A1(240)ABC');
  });

  test('an AI GS1\'s dictionary does not hold is unknown', () {
    expect(refused(reader.readStored('(01)06973325391877(21)A1(89)1')),
        CodeProblemReason.unknownAi);
    expect(
        refused(reader.readScan(
            const ScannedSymbol(Symbology.code128, ']C1891234'))),
        CodeProblemReason.unknownAi);
  });

  group('an unknown AI is quoted at most four digits, as the server does',
      () {
    CodeProblem problemOf(CodeReading reading) => switch (reading) {
          CodeRefused(:final problem) => problem,
          _ => throw StateError('not refused: $reading'),
        };

    test('stored', () {
      final problem = problemOf(
        reader.readStored('(01)06973325391877(${'9' * 500})1'),
      );
      expect(
        (problem.reason, problem.ai),
        (CodeProblemReason.unknownAi, '9999…'),
      );
    });

    test('scanned, where the engine cannot tell where the AI ends: none', () {
      final problem = problemOf(
        reader.readScan(
          const ScannedSymbol(Symbology.code128, ']C10106973325391877891ABC'),
        ),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.unknownAi, null));
    });

    test('typed', () {
      final problem = problemOf(
        reader.readTyped('(01)06973325391877(${'9' * 500})1'),
      );
      expect(
        (problem.reason, problem.ai),
        (CodeProblemReason.unknownAi, '9999…'),
      );
    });

    test('a short AI whole', () {
      final problem = problemOf(reader.readStored('(89)123'));
      expect((problem.reason, problem.ai), (CodeProblemReason.unknownAi, '89'));
    });
  });

  group('the engine\'s messages give the server\'s reasons', () {
    CodeProblem problemOf(CodeReading reading) => switch (reading) {
          CodeRefused(:final problem) => problem,
          _ => throw StateError('not refused: $reading'),
        };

    test('scan data no AI begins', () {
      final problem = problemOf(
        reader.readScan(const ScannedSymbol(Symbology.code128, ']C10Z123')),
      );
      expect(problem.reason, CodeProblemReason.unknownAi);
      expect(problem.engineMessage, startsWith('No known AI is a prefix of'));
    });

    test('a scanned batch longer than (10) allows', () {
      final problem = problemOf(
        reader.readScan(
          const ScannedSymbol(
            Symbology.code128,
            ']C10106973325391877'
            '10ABCDEFGHIJKLMNOPQRSTU',
          ),
        ),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, '10'));
    });

    test('a scanned GTIN cut short', () {
      final problem = problemOf(
        reader.readScan(const ScannedSymbol(Symbology.code128, ']C101069733')),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, '01'));
    });

    test('a typed ^, which the engine takes for FNC1', () {
      final problem = problemOf(
        reader.readTyped('(01)06973325391877(10)A^B(21)A1'),
      );
      expect(
        (problem.reason, problem.ai),
        (CodeProblemReason.badCharacter, '10'),
      );
    });

    test('a typed AI without data', () {
      final problem = problemOf(
        reader.readTyped('(01)06973325391877(10)(21)A1'),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, '10'));
    });

    test('typed text gives the reason a stored value gives', () {
      for (final (text, reason, ai) in [
        // An AI that is not digits is no element string.
        ('(ABC)1', CodeProblemReason.notElementStrings, null),
        ('(01)06973325391877(1A)2', CodeProblemReason.notElementStrings, null),
        // An AI without data, last.
        ('(01)06973325391877(10)', CodeProblemReason.badLength, '10'),
        // An AI GS1's dictionary does not hold.
        ('(01)06973325391877(21)A1(89)1', CodeProblemReason.unknownAi, '89'),
      ]) {
        final typed = problemOf(reader.readTyped(text));
        expect((typed.reason, typed.ai), (reason, ai), reason: text);
        final stored = problemOf(reader.readStored(text));
        expect((stored.reason, stored.ai), (reason, ai), reason: text);
      }
    });

    test('a Digital Link naming an AI GS1\'s dictionary does not hold', () {
      final problem = problemOf(
        reader.readScan(
          const ScannedSymbol(
            Symbology.dataMatrix,
            'https://id.gs1.org/01/06973325391877/21/A1?89=123',
          ),
        ),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.unknownAi, '89'));
    });

    test('a stored AI without data, last', () {
      final problem = problemOf(reader.readStored('(01)06973325391877(10)'));
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, '10'));
    });

    test('stored data longer than any AI\'s', () {
      final problem = problemOf(
        reader.readStored('(01)06973325391877(10)${'A' * 91}'),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, '10'));
    });

    test('a stored value longer than the engine reads, as a whole', () {
      final problem = problemOf(
        reader.readStored('(01)06973325391877(10)${'A' * 9000}'),
      );
      expect((problem.reason, problem.ai), (CodeProblemReason.badLength, null));
    });

    test('an unknown AI with data too long is unknown first', () {
      expect(refused(reader.readStored('(89)${'A' * 91}')),
          CodeProblemReason.unknownAi);
      expect(refused(reader.readStored('(01)06973325391877(89)')),
          CodeProblemReason.unknownAi);
    });

    test('a linter outside the usual problems: BAD_VALUE', () {
      final problem =
          problemOf(reader.readStored('(01)06973325391877(21)A1(422)000'));
      expect((problem.reason, problem.ai), (CodeProblemReason.badValue, '422'));
    });

    test('an element\'s problem comes before a later one\'s, as on upload', () {
      // A bad character in (01) and a (10) out of order: the server finds
      // (01)'s first, element by element.
      final problem = problemOf(
        reader.readStored('(01)0697332539187X(21)A1(10)B'),
      );
      expect(
        (problem.reason, problem.ai),
        (CodeProblemReason.badCharacter, '01'),
      );
    });
  });

  test('each isolate reads with its own engine', () async {
    Future<String> readOnAnotherIsolate(String typed) =>
        Isolate.run(() => '${ScannedCodeReader().readTyped(typed)}');
    final readings = await Future.wait([
      readOnAnotherIsolate('(21)032561AD7(01)06973325391877'),
      readOnAnotherIsolate('(00)069733253918768274'),
    ]);
    expect(readings, [
      'CodeRead((01)06973325391877(21)032561AD7)',
      'CodeRead((00)069733253918768274)',
    ]);
  });

  group('a code\'s identity, the part that names one thing', () {
    test('a bale\'s is its SSCC, typed alone or scanned whole', () {
      final whole = read(reader.readTyped(_baleLabel));
      final typed = read(reader.readTyped('(00)069733253918768274'));
      expect(whole.identity, '(00)069733253918768274');
      expect(typed.identity, whole.identity);
      expect(typed.value, isNot(whole.value));
    });

    test('a net\'s is its GTIN and serial, not its batch or date', () {
      final net = read(reader.readTyped(_net));
      expect(net.identity, '(01)06973325391877(21)032561AD7');
      expect(
        read(reader.readTyped('(01)06973325391877(21)032561AD7')).identity,
        net.identity,
      );
    });

    test('a serial holding a bracket keeps it escaped', () {
      expect(read(reader.readTyped(r'(01)06973325391877(21)A\(1')).identity,
          r'(01)06973325391877(21)A\(1');
    });

    test('a code that names no single thing has none', () {
      expect(
          read(reader.readTyped('(01)06973325391877(10)YE522545')).identity,
          isNull);
    });
  });

  group('one symbol of a label, read alone', () {
    test('the bale\'s content strip: its elements, without its SSCC', () {
      final read = reader.readSymbol(
        const ScannedSymbol(Symbology.code128, _baleContentStrip),
      ) as SymbolRead;
      expect(read.elements.join(),
          '(02)06973325391877(10)YE522545(11)251200(37)50');
      expect(read.holds('37'), isTrue);
      expect(read.holds('00'), isFalse);
    });

    test('the bale\'s SSCC strip', () {
      final read = reader.readSymbol(
        const ScannedSymbol(Symbology.code128, _baleSsccStrip),
      ) as SymbolRead;
      expect(read.elements.join(), '(00)069733253918768274');
    });

    test('a net\'s DataMatrix, sorted by AI', () {
      final read = reader.readSymbol(
        const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix),
      ) as SymbolRead;
      expect(read.elements.join(), _net);
    });

    test('without FNC1 holds no GS1 data', () {
      expect(
        reader.readSymbol(const ScannedSymbol(Symbology.code128, 'ABC-123')),
        isA<NotGs1Symbol>(),
      );
    });

    test('a check digit wrong in it is refused', () {
      final read = reader.readSymbol(
        ScannedSymbol(
            Symbology.code128, _baleSsccStrip.replaceFirst('8274', '8275')),
      );
      expect((read as CodeRefused).problem.reason,
          CodeProblemReason.checkDigit);
    });

    test('an AI GS1\'s dictionary does not hold is refused', () {
      final read = reader.readSymbol(
        const ScannedSymbol(
            Symbology.code128, ']C10106973325391877' '21A1$_gs' '891'),
      );
      expect((read as CodeRefused).problem.reason, CodeProblemReason.unknownAi);
    });
  });

  group('a label of two symbols, joined', () {
    test('the bale\'s two strips make its whole code, in either order', () {
      for (final symbols in [
        const [
          ScannedSymbol(Symbology.code128, _baleSsccStrip),
          ScannedSymbol(Symbology.code128, _baleContentStrip),
        ],
        const [
          ScannedSymbol(Symbology.code128, _baleContentStrip),
          ScannedSymbol(Symbology.code128, _baleSsccStrip),
        ],
      ]) {
        final code = read(reader.readLabel(symbols));
        expect(code.value, _baleLabel);
        expect(code.level, CodeLevel.logisticUnit);
        expect(code.data('37'), '50');
      }
    });

    test('the same as the label typed', () {
      final scanned = read(reader.readLabel(const [
        ScannedSymbol(Symbology.code128, _baleSsccStrip),
        ScannedSymbol(Symbology.code128, _baleContentStrip),
      ]));
      expect(scanned, read(reader.readTyped(_baleLabel)));
    });

    test('the content strip alone still needs its SSCC', () {
      expect(
        refused(reader.readLabel(const [
          ScannedSymbol(Symbology.code128, _baleContentStrip),
        ])),
        CodeProblemReason.requiredAi,
      );
    });

    test('one symbol alone reads as readScan reads it', () {
      final symbol =
          const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix);
      expect(read(reader.readLabel([symbol])), read(reader.readScan(symbol)));
    });

    test('two labels\' SSCCs together repeat (00) with other data', () {
      final reading = reader.readLabel([
        const ScannedSymbol(Symbology.code128, _baleSsccStrip),
        const ScannedSymbol(Symbology.code128, ']C100069733253918768281'),
      ]);
      expect(refused(reading), CodeProblemReason.repeatedAi);
      expect((reading as CodeRefused).problem.ai, '00');
    });

    test('a symbol without GS1 data in it is no code', () {
      expect(
        refused(reader.readLabel(const [
          ScannedSymbol(Symbology.code128, _baleSsccStrip),
          ScannedSymbol(Symbology.code128, 'ABC-123'),
        ])),
        CodeProblemReason.notElementStrings,
      );
    });

    test('no symbol is no code', () {
      expect(refused(reader.readLabel(const [])),
          CodeProblemReason.notElementStrings);
    });
  });

  group('an engine that cannot load', () {
    final failing = ScannedCodeReader.failingToLoad(
      ArgumentError(
        "Couldn't resolve native function 'gs1_encoder_init_ex': "
        "Failed to load dynamic library 'libgs1encoders.so'",
      ),
    );

    test('is reported, with its cause', () {
      expect(
        failing.loadEngine()?.cause,
        contains('Failed to load dynamic library'),
      );
    });

    test('every read says so, typed entry included', () {
      expect(
        failing.readScan(
          const ScannedSymbol(Symbology.dataMatrix, _netDataMatrix),
        ),
        isA<EngineUnavailable>(),
      );
      expect(failing.readTyped(_net), isA<EngineUnavailable>());
      expect(failing.readStored(_net), isA<EngineUnavailable>());
      expect(
        failing.readSymbol(
          const ScannedSymbol(Symbology.code128, _baleSsccStrip),
        ),
        isA<EngineUnavailable>(),
      );
      expect(
        failing.readLabel(const [
          ScannedSymbol(Symbology.code128, _baleSsccStrip),
          ScannedSymbol(Symbology.code128, _baleContentStrip),
        ]),
        isA<EngineUnavailable>(),
      );
    });

    test('nor does it touch this isolate’s engine', () {
      expect(reader.loadEngine(), isNull);
    });
  });
}
