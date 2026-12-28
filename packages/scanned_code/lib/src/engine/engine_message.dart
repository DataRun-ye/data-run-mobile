import '../code_problem.dart';
import 'gs1_engine.dart';

/// The AIs DataRun reads, as the server's `ApplicationIdentifier` lists them.
const dataRunAIs = {
  '00', '01', '02', '10', '11', '13', '15', '16', '17', '21', '30', '37', //
};

/// The problem an engine refusal names.
///
/// The engine gives no error code, only an English message (its `tr_EN.h`,
/// and its linters' `gs1_lint_err_str`, built with `GS1_LINTER_ERR_STR_EN`),
/// so the reason is read from the message of the pinned release; the
/// reader's tests pin the messages DataRun's codes meet. A message about an
/// AI that DataRun does not read is `UNKNOWN_AI`, as the server finds an
/// unknown AI before anything else about it. A message not known here is
/// `NOT_ELEMENT_STRINGS`: the code is refused all the same.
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
    final ais = [
      for (var group = 1; group <= match.groupCount; group++)
        if (_isAI(match.group(group))) match.group(group)!,
    ];
    final unknown = ais.where((ai) => !dataRunAIs.contains(ai));
    if (unknown.isNotEmpty) {
      return CodeProblem(
        CodeProblemReason.unknownAi,
        ai: quotedAi(unknown.first),
        engineMessage: detail,
      );
    }
    return CodeProblem(
      reasonOf(match),
      ai: ais.isEmpty ? null : ais.first,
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
    RegExp(r'^Multiple instances of AI \((\d+)\) have different values$'),
    _is(CodeProblemReason.repeatedAi),
  ),
  (
    RegExp(r'^Scan data contains illegal \^ character$'),
    _is(CodeProblemReason.badCharacter),
  ),
  (RegExp(r'^Maximum data length is '), _is(CodeProblemReason.badLength)),
];

/// The reason a linter's message gives, for the linters DataRun's AIs use:
/// the character sets, `csum`, `gcppos2` and `yymmd0`.
CodeProblemReason _linterReason(String linterMessage) {
  if (linterMessage.startsWith('A non-')) {
    // "A non-digit character …", "A non-CSET 82 character …"
    return CodeProblemReason.badCharacter;
  }
  if (linterMessage == 'The numeric check digit is incorrect.') {
    return CodeProblemReason.checkDigit;
  }
  if (linterMessage.startsWith('The date ')) {
    // "… contains an illegal month of the year.", "… day of the month."
    return CodeProblemReason.badDate;
  }
  if (linterMessage.startsWith('The component is too short') ||
      linterMessage.startsWith('The component is too long')) {
    return CodeProblemReason.badLength;
  }
  // "The GS1 Company Prefix is invalid.": gcppos2 without a prefix list
  // refuses only what is not digits.
  return CodeProblemReason.badCharacter;
}
