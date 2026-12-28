/// Why a value is not a code: the first problem found, checks in GS1's order
/// (syntax and check digits, then associations, then the field's settings).
///
/// The reasons are the server's (`CodeProblem.Reason` in data-run-api), so
/// the phone and an upload give the same one for the same code.
final class CodeProblem {
  const CodeProblem(this.reason, {this.ai, this.engineMessage});

  final CodeProblemReason reason;

  /// The AI the problem is about, when it is about one, e.g. `01` for a GTIN
  /// whose check digit is wrong. An AI DataRun does not read is quoted as
  /// the server quotes it ([quotedAi]): at most four digits.
  final String? ai;

  /// The engine's own words, in English, when the engine found the problem:
  /// for logs and reports, never for the person holding the phone.
  final String? engineMessage;

  @override
  String toString() => [
    reason.stableName,
    if (ai != null) '($ai)',
    if (engineMessage != null) engineMessage!,
  ].join(' ');
}

/// [digits], the number between an AI's brackets, as a refusal quotes it:
/// at most four digits, as many as the longest AI has, then an ellipsis, as
/// the server quotes it (`NormalizedCode.echoed` in data-run-api), so a long
/// run of digits is never echoed whole.
String quotedAi(String digits) =>
    digits.length <= 4 ? digits : '${digits.substring(0, 4)}…';

/// The problems, in the order they are looked for, each with its stable name
/// as the server and the shared test vectors write it.
enum CodeProblemReason {
  /// A reader's output: a symbology identifier (`]C1`, `]d2`) or a GS
  /// character.
  rawScan('RAW_SCAN'),

  /// Not element strings in brackets, `(AI)data`; for a symbol, no GS1 data.
  notElementStrings('NOT_ELEMENT_STRINGS'),

  /// An AI that DataRun does not read.
  unknownAi('UNKNOWN_AI'),

  /// An AI after a higher one: the value is not normalized.
  notSorted('NOT_SORTED'),

  /// An AI twice.
  repeatedAi('REPEATED_AI'),

  /// An AI's data too short or too long.
  badLength('BAD_LENGTH'),

  /// An AI's data holds a character its format does not allow.
  badCharacter('BAD_CHARACTER'),

  /// The check digit of `(00)`, `(01)` or `(02)` is wrong.
  checkDigit('CHECK_DIGIT'),

  /// A date AI's data is not a date, YYMMDD with day 00 allowed.
  badDate('BAD_DATE'),

  /// Two AIs that may not come together, such as `(01)` and `(37)`.
  excludedAi('EXCLUDED_AI'),

  /// An AI without the AIs it needs, such as `(37)` without `(00)` and
  /// `(02)`.
  requiredAi('REQUIRED_AI'),

  /// A well-formed code that names no single thing: neither `(00)`, nor
  /// `(01)` with `(21)`.
  noInstance('NO_INSTANCE'),

  /// A level the field does not accept (`scan.accepts`).
  levelNotAccepted('LEVEL_NOT_ACCEPTED'),

  /// A product that is not one of the field's GTINs (`scan.gtins`).
  productNotAccepted('PRODUCT_NOT_ACCEPTED');

  const CodeProblemReason(this.stableName);

  /// The name as the server and the shared test vectors write it.
  final String stableName;
}
