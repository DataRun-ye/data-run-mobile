import 'package:datarunmobile/core/exception/final_refusal.dart';
import 'package:datarunmobile/core/exception/server_failure.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server answers each refused item of an upload with its code first,
/// then its text ("E4127: This record was already received. ..."). Only the
/// codes a re-send of the same record can never pass are final; every other
/// failure keeps being sent again, as before.
void main() {
  test('the final codes are exactly the refusals a re-send can never pass',
      () {
    expect(FinalRefusal.codes, {'E4117', 'E4118', 'E4123', 'E4127', 'E4130'});
  });

  test('reads the code of a refused item as the server sends it', () {
    expect(
      FinalRefusal.codeOf(ServerFailure.fromResponseData(
        'E4127: This record was already received. Your change was not saved. '
        'Ask your supervisor to correct it.',
      )),
      'E4127',
    );
    expect(
      FinalRefusal.codeOf(ServerFailure.fromResponseData(
        'E4130: The code in `bale_code` (row 2 of `bales`) is not accepted: '
        'its product, GTIN 06291041500213, is not one this field takes',
      )),
      'E4130',
    );
    for (final code in FinalRefusal.codes) {
      expect(
        FinalRefusal.codeOf(ServerFailure.fromResponseData('$code: text')),
        code,
      );
    }
  });

  test('reads the code of a structured failure', () {
    expect(
      FinalRefusal.codeOf(ServerFailure.fromResponseData({
        'code': 'E4123',
        'message': 'Submission `x` is a `form` record',
      })),
      'E4123',
    );
  });

  test('every other failure is not final, so it is sent again', () {
    const retried = [
      // Access and configuration an administrator can change.
      'E4110: Submission validation Error: Assignment not found: a1',
      'E4114: your user is not part of the team t1 that created the '
          'submission: s1',
      'E4122: You may not submit form `f1` for assignment `a1`',
      'E4124: You may not change submission `s1`: it is not in an '
          'assignment and form you may submit',
      'E4125: You may not delete submission `s1`',
      'E4126: You may not change submission `s1`: another user made it',
      // Household lists that the server or the phone can still gain.
      'E4119: Reference `r1` is not available in the assignment '
          'organization unit',
      'E4120: Unknown Reference `r1` requires a valid definition',
      'E4121: Submission `s1` includes unused Reference definition `r1`',
      // Unexpected failures.
      'Server error: this submission was not saved. Send it again later; if '
          'it keeps failing, tell your supervisor.',
      'E41270: not a code',
      'see E4127: not at the start',
      '',
    ];
    for (final text in retried) {
      expect(
        FinalRefusal.codeOf(ServerFailure.fromResponseData(text)),
        isNull,
        reason: text,
      );
    }
    expect(FinalRefusal.codeOf(null), isNull);
  });
}
