import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:scanned_code/scanned_code.dart';

/// Why a read label is not taken, as the scan screens say it (scan-flow
/// design 1.2, R1-R6). R7, the reader or the camera failing, is the
/// screen's: it replaces the camera.
enum Refusal {
  /// R1: a label of a product that is not one of the field's GTINs.
  otherProduct,

  /// R2, or R2a when the field accepts one level: not a bale's or a net's
  /// label (a GTIN without a serial, an AI the field does not know, a
  /// level the field does not accept, a barcode without GS1 data).
  notALabel,

  /// R3 and R5: a check digit failed, or the code could not be parsed (a
  /// damaged or partial read). The same words: the next step is the same.
  unreadable,

  /// R4: a bale's content barcode in the frame for 3 s without its number.
  baleNumberMissing,

  /// R4b: a bale's number in the frame for 3 s without its count.
  countMissing,

  /// R6: the label's identity is already in another row of the open record.
  duplicate,
}

/// A hint while reading (design 1.3): no sound, no vibration; it leaves as
/// soon as its cause does. A session gives H1 and H2; H0 and H3 come from
/// the time nothing is read, which the screen keeps.
enum ScanHint {
  /// H0: nothing in view, the resting text under the frame.
  aim,

  /// H1: one barcode of a bale's label in the frame, the other not.
  bothBarcodes,

  /// H2: more than one label in the frame.
  moreThanOneLabel,

  /// H3: nothing read for a while with the camera running.
  notReading,
}

/// One of the two barcodes of a bale's label ([ScanSession.halfOf]).
enum BaleHalf {
  /// The bale's number, `(00)` alone.
  number,

  /// The bale's content: `(02)` or `(37)`, without `(00)`.
  content,
}

/// What a frame, or the time since the last one, changed.
sealed class ScanEvent {
  const ScanEvent();
}

/// A whole label passed every check.
final class LabelAccepted extends ScanEvent {
  const LabelAccepted(this.code);

  final NormalizedCode code;

  @override
  String toString() => 'LabelAccepted($code)';
}

/// A label read and refused.
final class LabelRefused extends ScanEvent {
  const LabelRefused(this.refusal, {this.row, this.baleNumber, this.problem});

  final Refusal refusal;

  /// For [Refusal.duplicate]: the row, counted from 1, that holds it.
  final int? row;

  /// For [Refusal.countMissing]: the bale's number as read, `(00)` alone, so
  /// typing its count starts from it.
  final NormalizedCode? baleNumber;

  /// The code's problem, when one refused it: for logs, never shown.
  final CodeProblem? problem;

  /// Whether it plays the refused signal: an incomplete label is neutral.
  bool get signalled =>
      refusal != Refusal.baleNumberMissing && refusal != Refusal.countMissing;

  @override
  String toString() => 'LabelRefused($refusal, row: $row, $problem)';
}

/// A hint shows while its cause stays in the frame.
final class LabelHint extends ScanEvent {
  const LabelHint(this.hint);

  final ScanHint hint;

  @override
  String toString() => 'LabelHint($hint)';
}

/// The labels that caused the last hint are gone from the frame.
final class FrameCleared extends ScanEvent {
  const FrameCleared();

  @override
  String toString() => 'FrameCleared()';
}

/// The reader cannot run on this phone (R7a).
final class ReaderUnavailable extends ScanEvent {
  const ReaderUnavailable(this.cause);

  final String cause;

  @override
  String toString() => 'ReaderUnavailable($cause)';
}

/// The row, counted from 1, of the open record that already holds [code]'s
/// identity, or null when none does (R6).
typedef DuplicateRow = int? Function(NormalizedCode code);

/// Turns the camera's frames into labels, from the time a scan screen
/// opens until it closes: which symbols make one label, when an incomplete
/// bale label becomes a refusal, which events repeat, and which code was
/// just accepted. It holds no camera and no widget, so a screen that closes
/// on an accept and one that keeps scanning use it alike.
///
/// A frame is the symbols the camera read at once that the scan screen's
/// frame holds (`symbolsInFrame`). The camera sends frames only while the
/// frame holds something, so a label's leaving is seen by time: [onTick].
class ScanSession {
  ScanSession({
    required ScannedCodeReader reader,
    required this.settings,
    this.duplicateRow,
    this.incompleteAfter = const Duration(seconds: 3),
    this.plainAfter = const Duration(seconds: 2),
    this.repeatAfter = const Duration(seconds: 5),
    this.acceptedIgnoredFor = const Duration(seconds: 3),
    this.goneAfter = const Duration(seconds: 1),
  }) : _reader = reader;

  final ScannedCodeReader _reader;
  final ScanSettings settings;

  /// The open record's duplicate check (R6); null for none.
  DuplicateRow? duplicateRow;

  /// How long one barcode of a bale label stays alone before H1 becomes R4
  /// or R4b.
  final Duration incompleteAfter;

  /// How long a barcode without GS1 data stays alone before it is R2.
  final Duration plainAfter;

  /// How often one code's message repeats while it stays in the frame.
  final Duration repeatAfter;

  /// How long an accepted code is ignored after it leaves the frame, so
  /// moving to the next label never reads the last one again.
  final Duration acceptedIgnoredFor;

  /// How long without a frame holding a label means it left.
  final Duration goneAfter;

  /// What one barcode alone has been in the frame since: its kind and
  /// value, and when it came.
  ({String key, DateTime since})? _alone;

  /// The last event's subject (the symbols that made it) and time, so the
  /// same message is not repeated within [repeatAfter].
  ({String subject, ScanEvent event, DateTime at})? _last;

  /// The code accepted last, and when it, or its bale number, was last in
  /// the frame.
  ({NormalizedCode code, DateTime seen})? _accepted;

  DateTime? _lastFrame;
  bool _hinting = false;

  /// The event [symbols], the frame read at [now], makes; null for none
  /// new (a frame that repeats the last one's message within
  /// [repeatAfter], or holds only a code just accepted).
  ScanEvent? onFrame(List<ScannedSymbol> symbols, DateTime now) {
    _lastFrame = now;
    if (symbols.isEmpty) return null;
    final readings = [for (final symbol in symbols) _reader.readSymbol(symbol)];
    for (final reading in readings) {
      if (reading is EngineUnavailable) return ReaderUnavailable(reading.cause);
    }
    final subject = _subjectOf(symbols);
    final decided = _decide(symbols, readings, now);
    if (decided is LabelHint) {
      _hinting = true;
      return decided;
    }
    _hinting = false;
    if (decided == null) return null;
    final last = _last;
    if (last != null &&
        last.subject == subject &&
        _sameEvent(last.event, decided) &&
        now.difference(last.at) < repeatAfter) {
      return null;
    }
    _last = (subject: subject, event: decided, at: now);
    if (decided is LabelAccepted) {
      _accepted = (code: decided.code, seen: now);
      _alone = null;
    }
    return decided;
  }

  /// What the time since the last frame changed at [now]: [FrameCleared]
  /// once the labels of a hint have left the frame.
  ScanEvent? onTick(DateTime now) {
    final last = _lastFrame;
    if (last == null || now.difference(last) < goneAfter) return null;
    _alone = null;
    if (_hinting) {
      _hinting = false;
      return const FrameCleared();
    }
    return null;
  }

  /// Which half of a bale's two-barcode label [symbol] is, as [onFrame]
  /// pairs them; null for any other symbol: a net's, a bale's whole label
  /// in one barcode, one without GS1 data, one refused.
  BaleHalf? halfOf(ScannedSymbol symbol) =>
      switch (_reader.readSymbol(symbol)) {
        SymbolRead read when _isContent(read) => BaleHalf.content,
        SymbolRead read when read.holds('00') && !_holdsContent(read) =>
          BaleHalf.number,
        _ => null,
      };

  /// Whether [read] holds a bale's content: `(02)` or `(37)`.
  static bool _holdsContent(SymbolRead read) =>
      read.holds('02') || read.holds('37');

  /// Whether [read] is a bale's content barcode: its content, no `(00)`.
  static bool _isContent(SymbolRead read) =>
      !read.holds('00') && _holdsContent(read);

  /// Forgets what is in the frame, as when the camera pauses for typed
  /// entry; an accepted code stays ignored as long as it would.
  void reset() {
    _alone = null;
    _last = null;
    _hinting = false;
  }

  ScanEvent? _decide(
    List<ScannedSymbol> symbols,
    List<SymbolReading> readings,
    DateTime now,
  ) {
    final read = <(ScannedSymbol, SymbolRead)>[
      for (var i = 0; i < symbols.length; i++)
        if (readings[i] case final SymbolRead symbol) (symbols[i], symbol),
    ];
    final refused = readings.whereType<CodeRefused>().toList();
    final plain = readings.whereType<NotGs1Symbol>().length;

    final baleNumbers = read.where((s) => s.$2.holds('00')).toList();
    final items = read.where((s) => !s.$2.holds('00') && s.$2.holds('01'));
    final contents = read.where((s) => _isContent(s.$2)).toList();

    if (baleNumbers.length + items.length > 1) {
      _alone = null;
      return const LabelHint(ScanHint.moreThanOneLabel);
    }
    if (baleNumbers.length == 1) {
      final (symbol, number) = baleNumbers.single;
      if (_holdsContent(number)) {
        return _judge(_reader.readLabel([symbol]), now);
      }
      if (contents.length == 1) {
        return _judge(_reader.readLabel([symbol, contents.single.$1]), now);
      }
      if (contents.length > 1) {
        _alone = null;
        return const LabelHint(ScanHint.moreThanOneLabel);
      }
      if (_justAccepted(now, number: number)) return null;
      if (refused.isNotEmpty) return _refusedSymbol(refused.first);
      return _incomplete('number ${number.elements.join()}', now,
          Refusal.countMissing,
          baleNumber: _baleNumberOf(symbol));
    }
    if (items.length == 1) {
      return _judge(_reader.readLabel([items.single.$1]), now);
    }
    if (contents.isNotEmpty) {
      if (_justAccepted(now, contents: [for (final c in contents) c.$2])) {
        return null;
      }
      if (refused.isNotEmpty) return _refusedSymbol(refused.first);
      return _incomplete('content ${contents.first.$2.elements.join()}', now,
          Refusal.baleNumberMissing);
    }
    if (refused.isNotEmpty) return _refusedSymbol(refused.first);
    if (read.isNotEmpty) {
      // GS1 data that names nothing and belongs to no bale's label.
      return _judge(_reader.readLabel([read.first.$1]), now);
    }
    if (plain > 0) {
      return _waited('plain', now, plainAfter)
          ? const LabelRefused(Refusal.notALabel)
          : null;
    }
    return null;
  }

  /// Whether one barcode of a bale's label alone is a part of the code just
  /// accepted, still in view as the camera moves off it: the bale [number]
  /// whose `(00)` is that code's, or [contents] whose element strings it
  /// all holds. A number is that bale's alone: its time in the frame is the
  /// code's, so it stays ignored as long as the code would
  /// ([acceptedIgnoredFor]). Contents are not: every bale of a batch
  /// carries the same, so they are ignored only until [acceptedIgnoredFor]
  /// has passed since the code was last seen, and never extend it; the next
  /// bale's contents alone are then told.
  bool _justAccepted(DateTime now,
      {SymbolRead? number, List<SymbolRead> contents = const []}) {
    final accepted = _accepted;
    if (accepted == null ||
        now.difference(accepted.seen) >= acceptedIgnoredFor) {
      return false;
    }
    final code = accepted.code;
    if (number != null) {
      if (!number.elements.any((element) =>
          element.ai == '00' && element.printed == code.identity)) {
        return false;
      }
      _accepted = (code: code, seen: now);
    } else if (contents.isEmpty ||
        !contents.every(
            (content) => content.elements.every(code.elements.contains))) {
      return false;
    }
    _alone = null;
    return true;
  }

  /// One barcode of a bale's label alone: H1, then after [incompleteAfter]
  /// its refusal.
  ScanEvent _incomplete(String key, DateTime now, Refusal refusal,
      {NormalizedCode? baleNumber}) {
    if (_waited(key, now, incompleteAfter)) {
      return LabelRefused(refusal, baleNumber: baleNumber);
    }
    return const LabelHint(ScanHint.bothBarcodes);
  }

  /// Whether what [key] names has been alone in the frame for [wait].
  bool _waited(String key, DateTime now, Duration wait) {
    final alone = _alone;
    if (alone == null || alone.key != key) {
      _alone = (key: key, since: now);
      return false;
    }
    return now.difference(alone.since) >= wait;
  }

  ScanEvent? _judge(CodeReading reading, DateTime now) {
    _alone = null;
    switch (reading) {
      case EngineUnavailable(:final cause):
        return ReaderUnavailable(cause);
      case CodeRefused(:final problem):
        return LabelRefused(refusalOf(problem), problem: problem);
      case CodeRead(:final code):
        final problem = settings.problemOf(code);
        if (problem != null) {
          return LabelRefused(refusalOf(problem), problem: problem);
        }
        final accepted = _accepted;
        if (accepted != null &&
            accepted.code.identity == code.identity &&
            now.difference(accepted.seen) < acceptedIgnoredFor) {
          _accepted = (code: accepted.code, seen: now);
          return null;
        }
        final row = duplicateRow?.call(code);
        if (row != null) return LabelRefused(Refusal.duplicate, row: row);
        return LabelAccepted(code);
    }
  }

  static ScanEvent _refusedSymbol(CodeRefused refused) =>
      LabelRefused(refusalOf(refused.problem), problem: refused.problem);

  NormalizedCode? _baleNumberOf(ScannedSymbol symbol) =>
      switch (_reader.readLabel([symbol])) {
        CodeRead(:final code) => code,
        _ => null,
      };

  static String _subjectOf(List<ScannedSymbol> symbols) =>
      (symbols.map((symbol) => symbol.rawValue).toList()..sort()).join('\n');

  static bool _sameEvent(ScanEvent a, ScanEvent b) => switch ((a, b)) {
        (LabelRefused a, LabelRefused b) =>
          a.refusal == b.refusal && a.row == b.row,
        (LabelAccepted a, LabelAccepted b) => a.code == b.code,
        _ => false,
      };

  /// The refusal a code's [problem] makes (design 1.2): a code that names
  /// a product the field does not list is R1; one that names no bale or
  /// net, or a level the field does not take, R2; a code that could not be
  /// read whole, R3 or R5.
  static Refusal refusalOf(CodeProblem problem) => switch (problem.reason) {
        CodeProblemReason.productNotAccepted => Refusal.otherProduct,
        CodeProblemReason.unknownAi ||
        CodeProblemReason.excludedAi ||
        CodeProblemReason.requiredAi ||
        CodeProblemReason.noInstance ||
        CodeProblemReason.levelNotAccepted =>
          Refusal.notALabel,
        CodeProblemReason.rawScan ||
        CodeProblemReason.notElementStrings ||
        CodeProblemReason.notSorted ||
        CodeProblemReason.repeatedAi ||
        CodeProblemReason.badLength ||
        CodeProblemReason.badCharacter ||
        CodeProblemReason.checkDigit ||
        CodeProblemReason.badDate ||
        CodeProblemReason.badValue =>
          Refusal.unreadable,
      };
}
