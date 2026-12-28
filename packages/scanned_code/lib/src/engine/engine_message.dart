import '../code_problem.dart';
import 'gs1_engine.dart';

/// The problem an engine refusal names, as data-run-api's `EngineRefusals`
/// reads it from the same engine's messages.
///
/// The engine gives no error code, only an English message (its `tr_EN.h`,
/// and its linters' `gs1_lint_err_str`, built with `GS1_LINTER_ERR_STR_EN`),
/// so the reason is read from the message of the pinned release. Every
/// message of that release is decided, and a test over the vendored source
/// (engine_messages_test) fails on one that is not. A linter's message not
/// known here is `BAD_VALUE`; any other message `NOT_ELEMENT_STRINGS`: the
/// code is refused all the same.
CodeProblem problemOfRefusal(EngineRefusal refusal) {
  final message = refusal.message;
  final detail = refusal.markup.isEmpty
      ? message
      : '$message ${refusal.markup}';
  for (final (pattern, reasonOf) in _messages) {
    final match = pattern.firstMatch(message);
    if (match == null) {
      continue;
    }
    final reason = reasonOf(match);
    final ai = match.groupCount >= 1 && _isAI(match.group(1))
        ? match.group(1)!
        : null;
    return CodeProblem(
      reason,
      ai: ai == null
          ? null
          : reason == CodeProblemReason.unknownAi
              ? quotedAi(ai)
              : ai,
      engineMessage: detail,
    );
  }
  return CodeProblem(
    CodeProblemReason.notElementStrings,
    engineMessage: detail,
  );
}

bool _isAI(String? text) => text != null && RegExp(r'^\d+$').hasMatch(text);

CodeProblemReason Function(RegExpMatch) _is(CodeProblemReason reason) =>
    (_) => reason;

/// Each message the engine gives about element strings, its groups the AIs
/// it names (a linter's message: the AI, then the linter's text).
final _messages = <(RegExp, CodeProblemReason Function(RegExpMatch))>[
  (RegExp(r'^Unrecognised AI: (\d*)'), _is(CodeProblemReason.unknownAi)),
  (RegExp(r'^No known AI is a prefix of: '), _is(CodeProblemReason.unknownAi)),
  (RegExp(r'^AI \((\d+)\) data is empty$'), _is(CodeProblemReason.badLength)),
  (
    RegExp(r'^AI \((\d+)\) data has incorrect length$'),
    _is(CodeProblemReason.badLength),
  ),
  (
    RegExp(r'^AI \((\d+)\) value is too (?:short|long)$'),
    _is(CodeProblemReason.badLength),
  ),
  (
    RegExp(r'^AI \((\d+)\) data is too long$'),
    _is(CodeProblemReason.badLength),
  ),
  (
    RegExp(r'^AI \((\d+)\) contains illegal \^ character$'),
    _is(CodeProblemReason.badCharacter),
  ),
  // A Digital Link URI's elements, in its path or its query.
  (
    RegExp(r'^AI \((\d+)\) value (?:path|query) element is empty$'),
    _is(CodeProblemReason.badLength),
  ),
  (
    RegExp(r'^Unknown AI \((\d+)\) in query parameters$'),
    _is(CodeProblemReason.unknownAi),
  ),
  (RegExp(r'^AI \((\d+)\) is duplicated$'), _is(CodeProblemReason.repeatedAi)),
  (RegExp(r'^AI \((\d+)\): (.*)$'), (match) => _linterReason(match.group(2)!)),
  (
    RegExp(r'^It is invalid to pair AI \((\d+)\) with AI \((\d+)\)$'),
    _is(CodeProblemReason.excludedAi),
  ),
  (
    RegExp(r'^Required AIs for AI \((\d+)\) are not satisfied: '),
    _is(CodeProblemReason.requiredAi),
  ),
  (
    RegExp(r'^Serial component must be present for AI \((\d+)\) when used '
        r'with AI \(8030\)$'),
    _is(CodeProblemReason.requiredAi),
  ),
  (
    RegExp(r'^Multiple instances of AI \((\d+)\) have different values$'),
    _is(CodeProblemReason.repeatedAi),
  ),
  (
    RegExp(r'^Scan data contains illegal \^ character$'),
    _is(CodeProblemReason.badCharacter),
  ),
  (
    RegExp(r'^(?:Maximum data length is |Too many AIs)'),
    _is(CodeProblemReason.badLength),
  ),
];

/// The reason a linter's message gives, for any AI, as the server reads it:
/// the character sets, the check digits and check characters, dates and
/// times, lengths; any other value an AI may not hold is BAD_VALUE.
CodeProblemReason _linterReason(String linter) {
  if (linter.startsWith('A non-digit character was found')) {
    return CodeProblemReason.badCharacter;
  }
  // "A non-CSET 82 character …", "The IBAN contains an invalid character.";
  // without a list of company prefixes, the prefix linters refuse only a
  // prefix that is not digits.
  if (linter.contains(' character was found where ') ||
      linter.contains('an invalid character') ||
      linter == 'The GS1 Company Prefix is invalid.') {
    return CodeProblemReason.badCharacter;
  }
  if (linter == 'The numeric check digit is incorrect.' ||
      linter == 'The alphanumeric check-character pair are incorrect.' ||
      linter ==
          'The IBAN is invalid since the check characters are incorrect.') {
    return CodeProblemReason.checkDigit;
  }
  if (linter.startsWith('The date contains an illegal') ||
      linter.startsWith('The time contains an illegal')) {
    return CodeProblemReason.badDate;
  }
  if (linter.contains(' too short') ||
      linter.contains('shorter than') ||
      linter.contains('must be 10 digits')) {
    return CodeProblemReason.badLength;
  }
  if (linter.contains(' too long')) {
    return CodeProblemReason.badLength;
  }
  return CodeProblemReason.badValue;
}
