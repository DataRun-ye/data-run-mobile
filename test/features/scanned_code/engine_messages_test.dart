// Every message the vendored engine can give, and the reason each reads as.
// The engine gives no error code, only English text, so its messages are
// mapped one by one (engine_message.dart); a new engine release can add or
// change one. These tests read the vendored source, so a message this app
// has not decided fails here, by name, before it reaches a phone.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';
import 'package:scanned_code/src/engine/engine_message.dart';
import 'package:scanned_code/src/engine/gs1_engine.dart';

const _engine = 'packages/scanned_code/third_party/gs1-syntax-engine/src/c-lib';

/// The engine's messages about element strings, by their name in tr_EN.h,
/// and the reason each gives.
const _aboutElementStrings = {
  'TR_EN_AI_DATA_IS_EMPTY': CodeProblemReason.badLength,
  'TR_EN_AI_DATA_HAS_INCORRECT_LENGTH': CodeProblemReason.badLength,
  'TR_EN_AI_VALUE_IS_TOO_SHORT': CodeProblemReason.badLength,
  'TR_EN_AI_VALUE_IS_TOO_LONG': CodeProblemReason.badLength,
  'TR_EN_AI_DATA_IS_TOO_LONG': CodeProblemReason.badLength,
  'TR_EN_DATA_TOO_LONG': CodeProblemReason.badLength,
  'TR_EN_AI_VALUE_PATH_ELEMENT_IS_EMPTY': CodeProblemReason.badLength,
  'TR_EN_AI_VALUE_QUERY_ELEMENT_IN_EMPTY': CodeProblemReason.badLength,
  'TR_EN_AI_CONTAINS_ILLEGAL_CARAT_CHARACTER': CodeProblemReason.badCharacter,
  'TR_EN_SCAN_DATA_CONTAINS_ILLEGAL_CARAT': CodeProblemReason.badCharacter,
  'TR_EN_AI_UNRECOGNISED': CodeProblemReason.unknownAi,
  'TR_EN_NO_AI_FOR_PREFIX': CodeProblemReason.unknownAi,
  'TR_EN_UNKNOWN_AI_IN_QUERY_PARAMS': CodeProblemReason.unknownAi,
  'TR_EN_INVALID_AI_PAIRS': CodeProblemReason.excludedAi,
  'TR_EN_REQUIRED_AIS_NOT_SATISFIED': CodeProblemReason.requiredAi,
  'TR_EN_INSTANCES_OF_AI_HAVE_DIFFERENT_VALUES': CodeProblemReason.repeatedAi,
  'TR_EN_DUPLICATE_AI': CodeProblemReason.repeatedAi,
  'TR_EN_SERIAL_NOT_PRESENT': CodeProblemReason.requiredAi,
  'TR_EN_TOO_MANY_AIS': CodeProblemReason.badLength,
};

/// The engine's other messages, by their name in tr_EN.h: about its own
/// tables, memory and options, Digital Link URIs as a whole, or symbols
/// DataRun never reads. Each reads as NOT_ELEMENT_STRINGS: the code is
/// refused all the same.
const _otherMessages = {
  'TR_EN_AI_TABLE_BROKEN_PREFIXES_DIFFER_IN_LENGTH',
  'TR_EN_AI_LINTER_ERROR', // its linter's text decides; see below
  'TR_EN_AI_PARSE_FAILED',
  'TR_EN_MISSING_FNC1_IN_FIRST_POSITION',
  'TR_EN_AI_DATA_EMPTY',
  'TR_EN_FAILED_TO_REALLOC_FOR_KEY_QUALIFIERS',
  'TR_EN_FAILED_TO_MALLOC_FOR_KEY_QUALIFIERS',
  'TR_EN_TOO_MANY_DL_KEY_QUALIFIERS',
  'TR_EN_URI_CONTAINS_ILLEGAL_CHARACTERS',
  'TR_EN_URI_CONTAINS_ILLEGAL_SCHEME',
  'TR_EN_URI_MISSING_DOMAIN_AND_PATH_INFO',
  'TR_EN_NO_GS1_DL_KEYS_FOUND_IN_PATH_INFO',
  'TR_EN_DECODED_AI_FROM_DL_PATH_INFO_CONTAINS_ILLEGAL_NULL',
  'TR_EN_DECODED_AI_VALUE_FROM_QUERY_PARAMS_CONTAINS_ILLEGAL_NULL',
  'TR_EN_INVALID_KEY_QUALIFIER_SEQUENCE',
  'TR_EN_AI_IS_NOT_VALID_DATA_ATTRIBUTE',
  'TR_EN_AI_SHOULD_BE_IN_PATH_INFO',
  'TR_EN_DL_URI_PARSE_FAILED',
  'TR_EN_CANNOT_CREATE_DL_URI_WITHOUT_PRIMARY_KEY_AI',
  'TR_EN_DL_URI_TOO_LONG',
  'TR_EN_UNKNOWN_SYMBOLOGY',
  'TR_EN_UNKNOWN_VALIDATION',
  'TR_EN_VALIDATION_CANNOT_BE_AMENDED',
  'TR_EN_PRIMARY_DATA_MUST_BE_N_DIGITS_WITHOUT_CHECK_DIGIT',
  'TR_EN_PRIMARY_DATA_MUST_BE_N_DIGITS',
  'TR_EN_PRIMARY_DATA_MUST_BE_ALL_DIGITS',
  'TR_EN_PRIMARY_DATA_CHECK_DIGIT_IS_INCORRECT',
  'TR_EN_PRIMARY_DATA_IS_TOO_LARGE',
  'TR_EN_MISSING_SYMBOLOGY_IDENTIFIER',
  'TR_EN_UNSUPPORTED_SYMBOLOGY_IDENTIFIER',
  'TR_EN_PRIMARY_SCAN_DATA_IS_TOO_SHORT',
  'TR_EN_PRIMARY_MESSAGE_IS_TOO_LONG',
  'TR_EN_PRIMARY_MESSAGE_MAY_ONLY_CONTAIN_DIGITS',
  'TR_EN_PRIMARY_MESSAGE_CHECK_DIGIT_IS_INCORRECT',
  'TR_EN_FAILED_TO_PROCESS_SCAN_DATA',
  'TR_EN_FORMAT_SPEC_FOR_OPT_COMPONENT_MISSING_RT_SQ_BRACKET',
  'TR_EN_UNKNOWN_CHARACTER_SET',
  'TR_EN_FORMAT_SPEC_TOO_SHORT',
  'TR_EN_AI_LENGTH_TOO_LONG',
  'TR_EN_AI_LENGTH_IS_NOT_A_NUMBER',
  'TR_EN_UNRECOGNISED_FORMAT_SPECIFICATION',
  'TR_EN_NUMBER_OF_LINTERS_EXCEEDS_IMPL_LIMIT',
  'TR_EN_UNKNOWN_LINTER',
  'TR_EN_ENTRY_TOO_LONG',
  'TR_EN_SYNTAX_DICTIONARY_CAPACITY_TOO_SMALL',
  'TR_EN_AI_RANGE_HAS_WRONG_WIDTH',
  'TR_EN_AIS_IN_RANGE_MUST_HAVE_EQUAL_WIDTH',
  'TR_EN_AIS_MUST_BE_NUMERIC',
  'TR_EN_AI_RANGE_PARTS_MAY_ONLY_DIFFER_IN_LAST_DIGIT',
  'TR_EN_AI_RANGE_END_MUST_EXCEED_RANGE_START',
  'TR_EN_AI_HAS_WRONG_WIDTH',
  'TR_EN_AI_MUST_BE_NUMERIC',
  'TR_EN_AIS_MUST_BE_IN_ASCENDING_ORDER',
  'TR_EN_TRUNCATED_AFTER_AI',
  'TR_EN_TRUNCATED_AFTER_FLAGS',
  'TR_EN_NUMBER_OF_AI_COMPONENTS_EXCEEDS_IMPL',
  'TR_EN_AI_IS_MISSING_COMPONENTS',
  'TR_EN_ONLY_FINAL_COMPONENT_MAY_HAVE_VARIABLE_LENGTH',
  'TR_EN_MANDATORY_COMPONENT_CANNOT_FOLLOW_OPTIONAL_COMPONENTS',
  'TR_EN_NO_FNC1_AI_MUST_BE_PREDEFINED_LENGTH',
  'TR_EN_ATTRIBUTE_NAME_REQUIRED_ON_LHS_OF_ASSIGNMENT',
  'TR_EN_ATTRIBUTE_NAME_CONTAINS_ILLEGAL_CHARACTERS',
  'TR_EN_ATTRIBUTE_VALUE_CONTAINS_ILLEGAL_CHARACTERS',
  'TR_EN_ATTRIBUTE_VALUE_REQUIRED_ON_RHS_OF_ASSIGNMENT',
  'TR_EN_ATTRIBUTE_AI_IS_NOT_WELL_FORMED',
  'TR_EN_SINGLETON_ATTRIBUTE_NAME_CONTAINS_ILLEGAL_CHARACTERS',
  'TR_EN_ATTRIBUTES_TOO_LONG',
  'TR_EN_FAILED_TO_ALLOCATE_MEMORY_FOR_ATTRS',
  'TR_EN_TITLE_CONTAINS_ILLEGAL_CHARACTERS',
  'TR_EN_FAILED_TO_ALLOCATE_MEMORY_FOR_TITLE',
  'TR_EN_FAILED_TO_ALLOCATE_AI_TABLE',
  'TR_EN_CANNOT_READ_FILE',
  'TR_EN_SYNTAX_DICTIONARY_LINE_EXCEEDS_IMPL',
  'TR_EN_SYNTAX_DICTIONARY_LINE_ERROR',
  'TR_EN_DOMAIN_CONTAINS_ILLEGAL_CHARACTERS',
};

/// Linters' messages and the reason each gives, as the server reads them
/// (data-run-api's `EngineRefusals`): the character sets, check digits and
/// check characters, dates and times, lengths. Any other is BAD_VALUE.
const _linters = {
  'The alphanumeric check-character pair are incorrect.':
      CodeProblemReason.checkDigit,
  'The IBAN is invalid since the check characters are incorrect.':
      CodeProblemReason.checkDigit,
  'The IBAN contains an invalid character.': CodeProblemReason.badCharacter,
  'The time contains an illegal hour.': CodeProblemReason.badDate,
  'A valid ISO 3166 three-digit country code is required.':
      CodeProblemReason.badValue,
  'A non-digit character was found where a digit is expected.':
      CodeProblemReason.badCharacter,
  'A non-CSET 82 character was found where a CSET 82 character is expected.':
      CodeProblemReason.badCharacter,
  'The numeric check digit is incorrect.': CodeProblemReason.checkDigit,
  'The component is too short to perform a numeric check digit calculation.':
      CodeProblemReason.badLength,
  'The GS1 Company Prefix is invalid.': CodeProblemReason.badCharacter,
  'The component is shorter than the minimum length GS1 Company Prefix.':
      CodeProblemReason.badLength,
  'The date is too short.': CodeProblemReason.badLength,
  'The date is too long.': CodeProblemReason.badLength,
  'The date contains an illegal month of the year.': CodeProblemReason.badDate,
  'The date contains an illegal day of the month.': CodeProblemReason.badDate,
};

/// How many messages the linter table of engine 1.4.1 holds, blanks
/// included. A release that changes the table changes the count.
const _linterMessages = 124;

void main() {
  final templates = {
    for (final match in RegExp(r'^#define (TR_EN_\w+) "(.*)"$', multiLine: true)
        .allMatches(File('$_engine/tr_EN.h').readAsStringSync()))
      match.group(1)!: match.group(2)!,
  };

  /// A message as the engine fills a template in: an AI where it names one.
  String filled(String template) => template
      .replaceAll('%.*s', '10')
      .replaceAll('%.4s', '9999')
      .replaceAll('%s', '10')
      .replaceAll('%c', '9')
      .replaceAll('%d', '20');

  CodeProblemReason reasonOf(String message) =>
      problemOfRefusal(EngineRefusal(message, '')).reason;

  test('every message of the vendored engine is decided here', () {
    final decided = {..._aboutElementStrings.keys, ..._otherMessages};
    expect(
      templates.keys.toSet().difference(decided),
      isEmpty,
      reason: 'a message this app has not decided: give it a reason in '
          'engine_message.dart, then list it here',
    );
    expect(decided.difference(templates.keys.toSet()), isEmpty,
        reason: 'a message the engine no longer gives');
  });

  test('each message about element strings gives its reason', () {
    for (final MapEntry(key: name, value: reason)
        in _aboutElementStrings.entries) {
      expect(reasonOf(filled(templates[name]!)), reason, reason: name);
    }
  });

  test('every other message gives NOT_ELEMENT_STRINGS', () {
    for (final name in _otherMessages.difference({'TR_EN_AI_LINTER_ERROR'})) {
      expect(
        reasonOf(filled(templates[name]!)),
        CodeProblemReason.notElementStrings,
        reason: name,
      );
    }
  });

  group('a linter\'s message', () {
    final dictionary =
        File('$_engine/syntax/gs1syntaxdictionary.c').readAsStringSync();
    final table = dictionary.substring(
      dictionary.indexOf('gs1_lint_err_str[] = {'),
      dictionary.indexOf('};', dictionary.indexOf('gs1_lint_err_str[] = {')),
    );
    final linterMessages = [
      for (final match in RegExp(r'^\s*"((?:[^"\\]|\\.)*)",', multiLine: true)
          .allMatches(table))
        match.group(1)!.replaceAll(r'\"', '"'),
    ];

    test('the table is the one these reasons were decided for', () {
      expect(linterMessages, hasLength(_linterMessages),
          reason: 'the linters changed: decide the new messages in '
              'engine_message.dart, then update the count');
      expect(linterMessages.toSet().containsAll(_linters.keys), isTrue,
          reason: 'a message decided here is not in the table');
    });

    test('gives its reason', () {
      for (final MapEntry(key: text, value: reason) in _linters.entries) {
        expect(reasonOf('AI (10): $text'), reason, reason: text);
      }
    });

    test('is always about the AI\'s value, never NOT_ELEMENT_STRINGS', () {
      for (final text in linterMessages) {
        if (text.isEmpty) continue;
        expect(
          reasonOf('AI (422): $text'),
          isIn(const {
            CodeProblemReason.badCharacter,
            CodeProblemReason.checkDigit,
            CodeProblemReason.badDate,
            CodeProblemReason.badLength,
            CodeProblemReason.badValue,
          }),
          reason: text,
        );
      }
    });
  });

  test('an AI the engine knows is the AI the problem is about', () {
    final problem = problemOfRefusal(const EngineRefusal(
        'AI (8030): The numeric check digit is incorrect.', ''));
    expect(problem.reason, CodeProblemReason.checkDigit);
    expect(problem.ai, '8030');
    expect(reasonOf('Unknown AI (89) in query parameters'),
        CodeProblemReason.unknownAi);
  });

  test('a message no engine gives reads as NOT_ELEMENT_STRINGS', () {
    expect(reasonOf('Something new went wrong'),
        CodeProblemReason.notElementStrings);
  });
}
