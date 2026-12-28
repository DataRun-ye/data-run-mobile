import 'package:meta/meta.dart';

import 'code_problem.dart';
import 'engine/engine_message.dart';
import 'engine/gs1_engine.dart';
import 'normalized_code.dart';

/// The kind of symbol the camera read, as its library reports it.
enum Symbology {
  /// Code 128; with FNC1 first, a GS1-128 symbol.
  code128,

  /// Data Matrix; with FNC1 first, a GS1 DataMatrix.
  dataMatrix,
}

/// One symbol as the camera read it: its kind and its raw value, as the
/// camera library returns it (ML Kit through mobile_scanner: a GS1-128 with
/// its symbology identifier `]C1`, a GS1 DataMatrix with a leading GS).
final class ScannedSymbol {
  const ScannedSymbol(this.symbology, this.rawValue);

  final Symbology symbology;
  final String rawValue;
}

/// What a read gave: a normalized code, the problem that refused it, or the
/// news that the engine cannot run on this phone.
sealed class CodeReading {
  const CodeReading();
}

/// What one symbol holds, read alone before it is joined with the other
/// symbols of its label ([ScannedCodeReader.readSymbol]): its element
/// strings, a symbol without GS1 data, the problem that refused it, or the
/// news that the engine cannot run on this phone.
sealed class SymbolReading {
  const SymbolReading();
}

/// A GS1 symbol's element strings, checked alone: their AIs known to GS1's
/// dictionary, their syntax, lengths and check digits. Not their
/// associations, which may need the label's other symbol: a bale's content
/// symbol, `(02)` and `(37)`, is valid only with the `(00)` of the other.
final class SymbolRead extends SymbolReading {
  const SymbolRead(this.elements);

  /// The element strings, sorted by AI, each once.
  final List<ElementString> elements;

  /// Whether this symbol holds [ai].
  bool holds(String ai) => elements.any((element) => element.ai == ai);

  @override
  String toString() => 'SymbolRead(${elements.join()})';
}

/// A symbol that holds no GS1 data: it does not begin with FNC1, as a plain
/// Code 128 or a DataMatrix of text does.
final class NotGs1Symbol extends SymbolReading {
  const NotGs1Symbol();

  @override
  String toString() => 'NotGs1Symbol()';
}

/// A code that passed the syntax and association checks. The field's own
/// settings are `ScannedCodeCheck`'s.
final class CodeRead extends CodeReading {
  const CodeRead(this.code);

  final NormalizedCode code;

  @override
  String toString() => 'CodeRead($code)';
}

/// A value that is not a code, and why.
final class CodeRefused extends CodeReading implements SymbolReading {
  const CodeRefused(this.problem);

  final CodeProblem problem;

  @override
  String toString() => 'CodeRefused($problem)';
}

/// The engine cannot run on this phone: its native library did not load, or
/// it failed its check on loading. Nothing can be read, typed entry included,
/// since typed text goes through the same engine.
final class EngineUnavailable extends CodeReading implements SymbolReading {
  const EngineUnavailable(this.cause);

  /// What failed, for logs and reports.
  final String cause;

  @override
  String toString() => 'EngineUnavailable($cause)';
}

/// Reads scanned-code values with GS1's Barcode Syntax Engine: a symbol the
/// camera read, a code typed from a label's printed text, or a stored value.
///
/// The engine loads on first use, once per isolate; each isolate has its own
/// instance. When it cannot load, every read returns [EngineUnavailable]: no
/// read throws for it.
final class ScannedCodeReader {
  /// A reader on this isolate's engine.
  ScannedCodeReader() : _load = _isolateEngine;

  /// A reader whose engine fails to load with [error], as a phone without a
  /// working native library would.
  @visibleForTesting
  ScannedCodeReader.failingToLoad(Object error)
    : _load = (() => _EngineLoad.of(() => throw error));

  final _EngineLoad Function() _load;

  /// Loads the engine if it is not loaded yet: null when it is ready,
  /// otherwise why it is unavailable.
  EngineUnavailable? loadEngine() => _load().unavailable;

  /// Reads one symbol as a whole code, its elements sorted by AI.
  CodeReading readScan(ScannedSymbol symbol) {
    final load = _load();
    final engine = load.engine;
    if (engine == null) {
      return load.unavailable!;
    }
    final scanData = _scanData(symbol);
    if (scanData == null) {
      return _refused(CodeProblemReason.notElementStrings);
    }
    return _normalized(
      engine.readScanData(_forEngine(scanData), requisites: false),
    );
  }

  /// Reads one symbol alone, for a label of more than one: its element
  /// strings, checked but for their associations ([SymbolRead]); or why
  /// they are refused; or [NotGs1Symbol] for a symbol without GS1 data.
  /// [readLabel] joins a label's symbols and checks them as one code.
  SymbolReading readSymbol(ScannedSymbol symbol) {
    final load = _load();
    final engine = load.engine;
    if (engine == null) {
      return load.unavailable!;
    }
    final scanData = _scanData(symbol);
    if (scanData == null) {
      return const NotGs1Symbol();
    }
    final read = engine.readScanData(_forEngine(scanData), requisites: false);
    switch (read) {
      case EngineRefusal():
        return CodeRefused(problemOfRefusal(read));
      case EngineElements(:final elements) when elements.isEmpty:
        return _refused(CodeProblemReason.notElementStrings);
      case EngineElements(:final elements):
        final byAi = <String, ElementString>{};
        for (final (ai, data) in elements) {
          final element = ElementString(ai, data);
          if ((byAi[ai] ?? element) != element) {
            return _refused(CodeProblemReason.repeatedAi, ai: ai);
          }
          byAi[ai] = element;
        }
        final sorted = byAi.values.toList()
          ..sort((a, b) => a.ai.compareTo(b.ai));
        return SymbolRead(List.unmodifiable(sorted));
    }
  }

  /// Reads a label of one or more symbols as one code: a bale's label is
  /// its SSCC symbol and its content symbol, one data set on two symbols
  /// (GS1 makes `(02)` and `(37)` valid only with the `(00)` of the same
  /// unit). The symbols' element strings are joined (an AI two symbols hold
  /// with the same data kept once, with other data REPEATED_AI), then
  /// checked as one stored value is, associations included.
  CodeReading readLabel(List<ScannedSymbol> symbols) {
    final elements = <ElementString>[];
    for (final symbol in symbols) {
      switch (readSymbol(symbol)) {
        case EngineUnavailable unavailable:
          return unavailable;
        case CodeRefused refused:
          return refused;
        case NotGs1Symbol():
          return _refused(CodeProblemReason.notElementStrings);
        case SymbolRead(elements: final read):
          elements.addAll(read);
      }
    }
    if (elements.isEmpty) {
      return _refused(CodeProblemReason.notElementStrings);
    }
    return readStored(_sortedOnce(elements));
  }

  /// Reads a code typed from a label's printed text (its HRI), element
  /// strings in brackets in any order, e.g.
  /// `(01)06973325391877(11)251200(10)YE522545(21)032561AD7`; a `(` in data
  /// is written `\(`. Every space is left out: labels print the text with
  /// spaces (`(01) 06973325391877 (21) …`), and no GS1 character set holds
  /// one.
  CodeReading readTyped(String text) {
    final load = _load();
    final engine = load.engine;
    if (engine == null) {
      return load.unavailable!;
    }
    if (_isRawScan(text.trim())) {
      return _refused(CodeProblemReason.rawScan);
    }
    final typed = text.replaceAll(_spaces, '');
    // The element strings as typed, in any order; then sorted and checked as
    // a stored value is, so typed text gets the reason a stored value gets.
    final elements = <ElementString>[];
    for (final element in _bracketed(typed)) {
      if (element == null) {
        return _refused(CodeProblemReason.notElementStrings);
      }
      elements.add(element);
    }
    return readStored(_sortedOnce(elements));
  }

  /// Reads a stored value as the server checks it on upload (data-run-api's
  /// `NormalizedCode.read`): it must already be a normalized code, sorted by
  /// AI, each AI once. The first problem is found in the server's order:
  /// each element string in turn (its AI known to GS1's dictionary, sorted
  /// and once, then its data), then the associations.
  CodeReading readStored(String value) {
    final load = _load();
    final engine = load.engine;
    if (engine == null) {
      return load.unavailable!;
    }
    if (_isRawScan(value)) {
      return _refused(CodeProblemReason.rawScan);
    }
    if (!value.startsWith('(')) {
      return _refused(CodeProblemReason.notElementStrings);
    }
    if (value.length > _maxInput) {
      return _refused(CodeProblemReason.badLength);
    }
    final elements = <ElementString>[];
    String? previous;
    for (final read in _bracketed(value)) {
      if (read == null) {
        return _refused(CodeProblemReason.notElementStrings);
      }
      final ai = read.ai;
      // The engine reads the element alone, without the associations, which
      // need the others. Data it cannot be given (none, which it reads as no
      // element, or more than any AI holds, which can overflow its buffer) is
      // a wrong length; the AI is still asked about, with a digit for data.
      final sendable = read.data.isNotEmpty && read.data.length <= _maxAiData;
      final problem = _problemOf(engine.readBracketed(
        ElementString(ai, sendable ? _forEngine(read.data) : '0').printed,
        requisites: false,
      ));
      if (problem?.reason == CodeProblemReason.unknownAi) {
        return CodeRefused(problem!);
      }
      if (previous != null && ai.compareTo(previous) <= 0) {
        return _refused(
          ai == previous
              ? CodeProblemReason.repeatedAi
              : CodeProblemReason.notSorted,
          ai: ai,
        );
      }
      if (!sendable) {
        return _refused(CodeProblemReason.badLength, ai: ai);
      }
      if (problem != null) {
        return CodeRefused(problem);
      }
      elements.add(read);
      previous = ai;
    }
    final code = NormalizedCode.checked(elements);
    final associations = engine.readBracketed(code.value, requisites: true);
    if (associations is EngineRefusal) {
      return CodeRefused(problemOfRefusal(associations));
    }
    return CodeRead(code);
  }

  /// The elements the engine read, as a normalized code: sorted by AI, an
  /// element repeated with the same data kept once (GS1 lets a label repeat
  /// an AI with the same value), then checked as a stored value is.
  CodeReading _normalized(EngineResult read) {
    switch (read) {
      case EngineRefusal():
        return CodeRefused(problemOfRefusal(read));
      case EngineElements(:final elements) when elements.isEmpty:
        return _refused(CodeProblemReason.notElementStrings);
      case EngineElements(:final elements):
        return readStored(
          _sortedOnce([
            for (final (ai, data) in elements) ElementString(ai, data),
          ]),
        );
    }
  }

  /// [elements] as a stored value is written: sorted by AI, an element
  /// repeated with the same data kept once (GS1 lets a label repeat an AI
  /// with the same value). An AI repeated with other data stays twice, for
  /// [readStored] to refuse.
  static String _sortedOnce(Iterable<ElementString> elements) {
    final sorted = elements.toSet().toList()
      ..sort((a, b) => a.ai.compareTo(b.ai));
    return sorted.map((element) => element.printed).join();
  }

  /// The element strings of bracketed text, one by one as [value] holds
  /// them, `\(` in data read as `(`; null where it holds no element string
  /// (it does not start with `(`, or an AI is not closed or not digits),
  /// and nothing after.
  static Iterable<ElementString?> _bracketed(String value) sync* {
    if (!value.startsWith('(')) {
      yield null;
      return;
    }
    var at = 0;
    while (at < value.length) {
      final close = value.indexOf(')', at + 1);
      if (close < 0) {
        yield null;
        return;
      }
      final ai = value.substring(at + 1, close);
      if (!_digits.hasMatch(ai)) {
        yield null;
        return;
      }
      final data = StringBuffer();
      at = close + 1;
      while (at < value.length && value[at] != '(') {
        if (value[at] == r'\' &&
            at + 1 < value.length &&
            value[at + 1] == '(') {
          at++;
        }
        data.write(value[at]);
        at++;
      }
      yield ElementString(ai, data.toString());
    }
  }

  /// The longest data of any AI in GS1's dictionary; longer data is never
  /// sent to the engine.
  static const _maxAiData = 90;

  /// The longest input the engine reads, its `MAX_DATA`.
  static const _maxInput = 8191;

  static CodeProblem? _problemOf(EngineResult read) =>
      read is EngineRefusal ? problemOfRefusal(read) : null;

  static final _digits = RegExp(r'^\d+$');

  static final _spaces = RegExp(r'\s');

  static const _gs = '\x1D';

  static bool _isRawScan(String value) =>
      value.startsWith(']') || value.contains(_gs);

  static CodeRefused _refused(CodeProblemReason reason, {String? ai}) =>
      CodeRefused(CodeProblem(reason, ai: ai));

  /// The scan data the engine reads for [symbol]: its symbology identifier,
  /// then its data; null when the symbol holds no GS1 data.
  ///
  /// A GS1 symbol begins with FNC1, which the camera library returns as a
  /// leading GS (DataMatrix) or as the identifier `]C1` (Code 128). The engine
  /// refuses the leading GS after `]d2`, so it is dropped; a GS inside the
  /// data is a separator and stays.
  static String? _scanData(ScannedSymbol symbol) {
    final raw = symbol.rawValue;
    switch (symbol.symbology) {
      case Symbology.dataMatrix:
        if (raw.startsWith(']d')) {
          return raw;
        }
        if (raw.startsWith(_gs)) {
          return ']d2${raw.substring(1)}';
        }
        final lower = raw.toLowerCase();
        if (lower.startsWith('https://') || lower.startsWith('http://')) {
          return ']d1$raw'; // a GS1 Digital Link URI
        }
        return null;
      case Symbology.code128:
        if (raw.startsWith(']C1')) {
          return raw;
        }
        if (raw.startsWith(_gs)) {
          return ']C1${raw.substring(1)}';
        }
        return null;
    }
  }

  /// [text] as the engine can read it: a character it would misread (a
  /// control character other than GS, `|`, which it reads as a composite
  /// symbol's separator, or a character outside ASCII, whose UTF-8 bytes it
  /// would count one by one) becomes `^`, which the engine refuses in every
  /// AI's data (it is its own FNC1) and in scan data, and which no Digital
  /// Link URI may hold. So a code holding one is always refused for a bad
  /// character: at its AI in element strings, as a whole in scan data. Not
  /// `#`: CSET 39, which (8010) uses, allows it, and a URI reads it as its
  /// fragment's start.
  static String _forEngine(String text) {
    final out = StringBuffer();
    for (final unit in text.codeUnits) {
      final misread =
          (unit < 0x20 && unit != 0x1D) || unit == 0x7C || unit > 0x7E;
      out.writeCharCode(misread ? _misread : unit);
    }
    return out.toString();
  }

  /// `^`, what [_forEngine] gives the engine for a character it would
  /// misread.
  static const _misread = 0x5E;
}

/// The engine of one isolate, loaded on first use. A static is per isolate,
/// so each isolate loads its own instance and none is shared.
_EngineLoad? _isolateLoad;

_EngineLoad _isolateEngine() => _isolateLoad ??= _EngineLoad.of(Gs1Engine.open);

/// An engine loaded and checked, or why it is unavailable.
final class _EngineLoad {
  const _EngineLoad._(this.engine, this.unavailable);

  /// Opens an engine and checks it: a library that does not load, a symbol it
  /// lacks, or an engine that reads wrongly all leave it unavailable. The
  /// check calls every function the reader uses, so none fails later.
  factory _EngineLoad.of(Gs1Engine Function() open) {
    try {
      final engine = open();
      final fault = _fault(engine);
      return fault == null
          ? _EngineLoad._(engine, null)
          : _EngineLoad._(null, EngineUnavailable('check failed: $fault'));
    } on Object catch (error) {
      // A library that cannot load throws an ArgumentError from the first
      // native call: an Error, caught here on purpose, once per isolate.
      return _EngineLoad._(null, EngineUnavailable('$error'));
    }
  }

  final Gs1Engine? engine;
  final EngineUnavailable? unavailable;

  /// What is wrong with [engine]'s reads of three known codes, or null.
  static String? _fault(Gs1Engine engine) {
    final net = engine.readBracketed(
      '(01)06973325391877(21)A1',
      requisites: true,
    );
    if (net is! EngineElements ||
        net.elements.length != 2 ||
        net.elements.first != ('01', '06973325391877') ||
        net.elements.last != ('21', 'A1')) {
      return 'a net read as $net';
    }
    final bale = engine.readScanData(
      ']C100069733253918768274',
      requisites: true,
    );
    if (bale is! EngineElements ||
        bale.elements.length != 1 ||
        bale.elements.single != ('00', '069733253918768274')) {
      return 'a bale read as $bale';
    }
    final wrong = engine.readBracketed(
      '(00)069733253918768275',
      requisites: true,
    );
    if (wrong is! EngineRefusal ||
        problemOfRefusal(wrong).reason != CodeProblemReason.checkDigit) {
      return 'a wrong check digit read as $wrong';
    }
    return null;
  }
}
