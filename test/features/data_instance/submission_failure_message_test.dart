import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_failure_dialog.dart';
import 'package:datarunmobile/features/data_instance/presentation/submission_sync_failure_message.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every code the server can answer for one item of an upload: the
/// ErrorCodes that data-run-api raises while it saves one submission
/// (`ErrorCode.java` and its raisers at 6.5.12, `3b6655d8`): E4110
/// (DomainValidationException: no or unknown assignment), E4114 and E4122
/// (SubmissionUploads), E4117 to E4121 (Reference values), E4123 to E4126
/// (StoredSubmissionGuard) and E4127. E4111 to E4113, E4115 and E4116 are
/// reserved and never raised, so they have no message. Since
/// 6.5.13 the two answers that had no code lead with E4128 and E4129
/// (`ErrorCode.java` on release/6.5.13); from the scanned-code release,
/// E4130 refuses a scanned code its field does not accept.
const _serverItemCodes = [
  'E4110',
  'E4114',
  'E4117',
  'E4118',
  'E4119',
  'E4120',
  'E4121',
  'E4122',
  'E4123',
  'E4124',
  'E4125',
  'E4126',
  'E4127',
  'E4128',
  'E4129',
  'E4130',
];

/// The server answers each refused item with its code first, then its
/// English text (`SubmissionUploads.failureMessage`).
String _stored(String code) => FailureSnapshot.fromServerResponse(
        '$code: English text from the server, `uid-1`')
    .encode();

final _arabic = RegExp(r'[؀-ۿ]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('a refused upload item', () {
    setUp(() => S.load(const Locale('ar')));

    test('shows a plain Arabic message for every code the server can send', () {
      final messages = <String, String>{};
      for (final code in _serverItemCodes) {
        final message = submissionSyncFailureMessage(_stored(code));
        expect(message, isNot(contains('English text')), reason: code);
        expect(message, isNot(contains('uid-1')), reason: code);
        expect(_arabic.hasMatch(message), isTrue, reason: '$code: $message');
        messages[code] = message;
      }
      expect(messages.values.toSet(), hasLength(_serverItemCodes.length),
          reason: 'each code says what is wrong in its own words');
    });

    test(
        'every code whose remedy is an edit says to make the record final '
        '(N7)', () async {
      // An edited record is a draft, and a draft is never sent.
      for (final code in ['E4117', 'E4118', 'E4119', 'E4120', 'E4130']) {
        expect(submissionSyncFailureMessage(_stored(code)),
            contains('اضغط «بيانات نهائية»'),
            reason: code);
      }
      await S.load(const Locale('en'));
      expect(submissionSyncFailureMessage(_stored('E4119')),
          contains('tap Final data'));
      await S.load(const Locale('ar'));
    });

    test('a code already translated keeps its text', () {
      final kept = {
        'E4110': S.current.submissionRejected,
        'E4114': S.current.submissionTeamAccessDenied,
        'E4117': S.current.refusedInvalidHousehold,
        'E4118': S.current.refusedHouseholdRepeated,
        'E4123': S.current.refusedOtherForm,
        'E4127': S.current.refusedChangeNotSaved,
      };
      for (final MapEntry(key: code, value: text) in kept.entries) {
        expect(submissionSyncFailureMessage(_stored(code)), text, reason: code);
      }
    });

    test(
        'a scanned code refused names its field by the form\'s label, and its '
        'row; never the field\'s internal name or the server\'s English',
        () async {
      String shown(String text, {String? Function(String)? fieldLabel}) =>
          submissionSyncFailureMessage(
              FailureSnapshot.fromServerResponse(text).encode(),
              fieldLabel: fieldLabel);
      const why = 'is not accepted: it is the code as the camera read it, as '
          'app versions before the scanned-code release send it: update the '
          'app, then scan it again';
      String? label(String name) => const {
            'bale_code': 'رمز البندل',
            'net_code': 'رمز الناموسية',
            'waybill': 'بوليصة الشحن',
          }[name];

      expect(
          shown('E4130: The code in `bale_code` (row 2 of `bales`) $why',
              fieldLabel: label),
          S.current.refusedScannedCodeInRow(
              '\u20662\u2069', '\u2068رمز البندل\u2069'));
      expect(
          shown(
              'E4130: The code in `net_code` (row 2 of `nets`, row 3 of '
              '`bales`) $why',
              fieldLabel: label),
          S.current.refusedScannedCodeInRow(
              '\u20663.2\u2069', '\u2068رمز الناموسية\u2069'),
          reason: 'a nested row: the outer row first');
      expect(shown('E4130: The code in `waybill` $why', fieldLabel: label),
          S.current.refusedScannedCodeIn('\u2068بوليصة الشحن\u2069'));

      // No label known (the form no longer has the field, or none is
      // given): the row alone, or no place.
      expect(shown('E4130: The code in `bale_code` (row 2 of `bales`) $why'),
          S.current.refusedScannedCodeAtRow('\u20662\u2069'));
      expect(shown('E4130: The code in `waybill` $why'),
          S.current.refusedScannedCode);
      expect(
          shown('E4130: The code in `gone` (row 4 of `bales`) $why',
              fieldLabel: label),
          S.current.refusedScannedCodeAtRow('\u20664\u2069'));
      expect(shown('E4130: another text'), S.current.refusedScannedCode);
      for (final text in [
        shown('E4130: The code in `bale_code` (row 2 of `bales`) $why'),
        shown('E4130: The code in `bale_code` (row 2 of `bales`) $why',
            fieldLabel: label),
        shown('E4130: The code in `waybill` $why'),
        shown('E4130: The code in `waybill` $why', fieldLabel: label),
      ]) {
        expect(text, isNot(contains('camera')));
        expect(text, isNot(contains('bale_code')));
        expect(text, isNot(contains('waybill')));
        expect(text, contains('اضغط «بيانات نهائية»'));
      }
    });

    test('a field\'s label is read from the form in the phone\'s language',
        () {
      final fields = [
        FieldTemplate(
          id: 'f1',
          name: 'bale_code',
          type: ValueType.ScannedCode,
          label: IMap(const {'ar': 'رمز البندل', 'en': 'Bale code'}),
        ),
        FieldTemplate(id: 'f2', name: 'no_label', type: ValueType.Text),
      ];
      expect(fieldLabelIn(fields, 'bale_code', 'ar'), 'رمز البندل');
      expect(fieldLabelIn(fields, 'bale_code', 'en'), 'Bale code');
      expect(fieldLabelIn(fields, 'bale_code', 'fr'), 'رمز البندل',
          reason: 'another language: the form\'s first');
      expect(fieldLabelIn(fields, 'no_label', 'ar'), isNull);
      expect(fieldLabelIn(fields, 'missing', 'ar'), isNull);
    });

    test('an English phone shows English, never the server text', () async {
      await S.load(const Locale('en'));
      for (final code in _serverItemCodes) {
        final message = submissionSyncFailureMessage(_stored(code));
        expect(message, isNot(contains('English text')), reason: code);
        expect(_arabic.hasMatch(message), isFalse, reason: code);
      }
    });

    test('its code is kept for support', () {
      expect(submissionFailureCode(_stored('E4122')), 'E4122');
      expect(
        submissionFailureCode(FailureSnapshot.fromServerResponse(
          const {'error_code': 'e4114', 'message': 'structured'},
        ).encode()),
        'E4114',
      );
      expect(
        submissionFailureCode(const FailureSnapshot(
          errorCode: DRunErrorCode.networkConnectionFailed,
        ).encode()),
        isNull,
        reason: 'a failed request names no code',
      );
      expect(submissionFailureCode(null), isNull);
    });
  });

  group('a refused item whose answer carries no code (N6)', () {
    // The server's own texts at 6.5.12 (TemplateVersionResolver,
    // SubmissionUploads.UNEXPECTED_FAILURE); the form's uid is invented.
    final versionGone = FailureSnapshot.fromServerResponse(
            'Form version 3 of form Fq9aXk2LmN1 is not on the server')
        .encode();
    final unexpected = FailureSnapshot.fromServerResponse(
            'Server error: this submission was not saved. Send it again '
            'later; if it keeps failing, tell your supervisor.')
        .encode();

    test('the two the server sends show their own Arabic, never its English '
        'or the uid', () async {
      await S.load(const Locale('ar'));
      final version = submissionSyncFailureMessage(versionGone);
      final server = submissionSyncFailureMessage(unexpected);

      expect(version, S.current.submissionFormVersionNotOnServer);
      expect(server, S.current.submissionServerError);
      for (final message in [version, server]) {
        expect(_arabic.hasMatch(message), isTrue, reason: message);
        expect(message, isNot(contains('Fq9aXk2LmN1')));
        expect(message, isNot(contains('submission was not saved')));
      }
      expect(version, isNot(server));
      expect(submissionFailureCode(versionGone), isNull);

      await S.load(const Locale('en'));
      expect(submissionSyncFailureMessage(versionGone),
          S.current.submissionFormVersionNotOnServer);
      expect(submissionSyncFailureMessage(versionGone),
          isNot(contains('Fq9aXk2LmN1')));
    });

    test(
        'an item answered with no text at all: the record\'s own message, '
        'which says it is sent again; never that the form has errors',
        () async {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        await S.load(locale);
        expect(
            submissionSyncFailureMessage(
                FailureSnapshot.fromServerResponse(null).encode()),
            S.current.submissionServerError,
            reason: locale.languageCode);
      }
      await S.load(const Locale('ar'));
    });

    test(
        'any other text, without a code or with one this app does not know '
        'yet, is not shown: the record\'s own message, its code beside it',
        () async {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        await S.load(locale);
        for (final text in [
          'Assignment is required',
          'E4199: Team abc may not send form def',
        ]) {
          final stored = FailureSnapshot.fromServerResponse(text).encode();
          expect(submissionSyncFailureMessage(stored),
              S.current.submissionServerError,
              reason: '${locale.languageCode}: $text');
        }
      }
      expect(
          submissionFailureCode(
              FailureSnapshot.fromServerResponse('E4199: Team abc may not')
                  .encode()),
          'E4199');
      await S.load(const Locale('ar'));
    });
  });

  group('a record that could not be sent from the phone (N4)', () {
    const localCodes = [
      DRunErrorCode.uploadFormVersionMissing,
      DRunErrorCode.uploadInvalidHousehold,
      DRunErrorCode.uploadAssignmentMissing,
      DRunErrorCode.uploadNoAssignment,
    ];

    test('says why in Arabic, each in its own words, never "something went '
        'wrong"', () async {
      await S.load(const Locale('ar'));
      final messages = {
        for (final code in localCodes)
          code: submissionSyncFailureMessage(
              FailureSnapshot(errorCode: code).encode()),
      };
      for (final MapEntry(key: code, value: message) in messages.entries) {
        expect(_arabic.hasMatch(message), isTrue, reason: '$code');
        expect(message, isNot(S.current.generalErrorTitle), reason: '$code');
        expect(message, startsWith('لم يُرسل هذا السجل'), reason: '$code');
      }
      expect(messages.values.toSet(), hasLength(localCodes.length));
      // An invalid list entry: what to do, as E4117 says it, in words
      // that fit any list, not one activity's.
      expect(messages[DRunErrorCode.uploadInvalidHousehold],
          contains('اختره من القائمة'));
      // A record without an assignment: syncing cannot help (N2); it is a
      // technical fault, for the system administrator. One whose
      // assignment is missing: syncing can.
      expect(messages[DRunErrorCode.uploadNoAssignment],
          allOf(isNot(contains('زامن')), contains('أبلغ مسؤول النظام')));
      expect(messages[DRunErrorCode.uploadAssignmentMissing], contains('زامن'));
      await S.load(const Locale('en'));
      expect(
          submissionSyncFailureMessage(
              FailureSnapshot(errorCode: DRunErrorCode.uploadNoAssignment)
                  .encode()),
          allOf(isNot(contains('Sync')), contains('your system admin')));
      for (final code in localCodes) {
        expect(
            _arabic.hasMatch(submissionSyncFailureMessage(
                FailureSnapshot(errorCode: code).encode())),
            isFalse,
            reason: '$code');
      }
    });
  });

  group('the dialog that explains a record that was not sent', () {
    Future<void> open(
      WidgetTester tester, {
      required String? storedFailure,
      bool refused = false,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        locale: const Locale('ar'),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showSubmissionFailure(
                  context,
                  refused: refused,
                  storedFailure: storedFailure,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'shows the whole message on a 320 dp phone, and the code in small '
        'text', (tester) async {
      final stored = _stored('E4119');
      await open(tester, storedFailure: stored);

      final message = submissionSyncFailureMessage(stored);
      expect(find.text(S.current.syncFailed), findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
          of: find.byType(AlertDialog), matching: find.text(message)));
      expect(paragraph.didExceedMaxLines, isFalse,
          reason: 'nothing of the message is cut');

      final code = find.descendant(
          of: find.byType(AlertDialog), matching: find.text('E4119'));
      expect(code, findsOneWidget);
      final codeSize =
          tester.renderObject<RenderParagraph>(code).text.style!.fontSize!;
      final messageSize = paragraph.text.style!.fontSize!;
      expect(codeSize, lessThan(messageSize), reason: 'small, for support');
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(S.current.ok));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('names a refused record as refused', (tester) async {
      await open(tester, storedFailure: _stored('E4117'), refused: true);

      expect(find.text(S.current.refused), findsOneWidget);
      expect(find.text(S.current.refusedInvalidHousehold), findsOneWidget);
      expect(find.text('E4117'), findsOneWidget);
    });

    testWidgets(
        'a failure that cannot be read says «فشل الإرسال» once, as the '
        'title, and under it the record\'s own message', (tester) async {
      await open(tester,
          storedFailure:
              'DioException [receive timeout]: receiveTimeout after 100 s');

      expect(find.text(S.current.syncFailed), findsOneWidget);
      expect(find.text(S.current.submissionServerError), findsOneWidget);
      expect(find.textContaining('DioException'), findsNothing);
    });

    testWidgets('a failed request shows no code', (tester) async {
      await open(
        tester,
        storedFailure: const FailureSnapshot(
          errorCode: DRunErrorCode.networkConnectionFailed,
        ).encode(),
      );

      expect(find.text(S.current.networkConnectionFailed), findsOneWidget);
      expect(find.textContaining(RegExp(r'^E\d{4}$')), findsNothing);
    });
  });
}
