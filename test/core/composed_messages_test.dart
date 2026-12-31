import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/data/record_placement.dart' show teamLabelOf;
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

/// The texts the screens once joined in code ('$value! ${…}',
/// '${team} $code', 'v$n'), each now one message: what each says, in both
/// languages, with its value where the words put it.
void main() {
  const lri = '\u2066', fsi = '\u2068', pdi = '\u2069';

  test('in Arabic', () async {
    await S.load(const Locale('ar'));
    final s = S.current;
    expect({
      'cellError': s.cellError('12'),
      'fieldWarning': s.fieldWarning('العدد كبير'),
      'weekOfYear': s.weekOfYear('2026', '07'),
      'weekOfYearPicker': s.weekOfYearPicker('7', '2026'),
      'dateOfBirthIs': s.dateOfBirthIs('5 يناير 2020'),
      'editRowTitle': s.editRowTitle('Members'),
      'deleteCount': s.deleteCount(3),
      'appVersionLine': s.appVersionLine('6.2.0', '64'),
      'formVersionBadge': s.formVersionBadge('4'),
      'errorOpeningForm': s.errorOpeningForm('السبب'),
      'lastSyncAt': s.lastSyncAt('منذ 5 دقائق'),
    }, {
      'cellError': '12 · فيه خطأ',
      'fieldWarning': 'تنبيه: العدد كبير',
      'weekOfYear': '2026، الأسبوع 07',
      'weekOfYearPicker': 'الأسبوع 7 من عام 2026',
      'dateOfBirthIs': 'تاريخ الميلاد: 5 يناير 2020',
      'editRowTitle': 'تعديل: ${fsi}Members$pdi',
      'deleteCount': 'حذف (3)',
      'appVersionLine': '${lri}6.2.0 (64)$pdi',
      'formVersionBadge': 'نسخة 4',
      'errorOpeningForm': 'تعذّر فتح الاستمارة: السبب',
      'lastSyncAt': 'آخر مزامنة: منذ 5 دقائق',
    });
  });

  test('in English', () async {
    await S.load(const Locale('en'));
    final s = S.current;
    expect({
      'cellError': s.cellError('12'),
      'fieldWarning': s.fieldWarning('Too many'),
      'weekOfYear': s.weekOfYear('2026', '07'),
      'weekOfYearPicker': s.weekOfYearPicker('7', '2026'),
      'dateOfBirthIs': s.dateOfBirthIs('Jan 5, 2020'),
      'editRowTitle': s.editRowTitle('Members'),
      'deleteCount': s.deleteCount(3),
      'appVersionLine': s.appVersionLine('6.2.0', '64'),
      'formVersionBadge': s.formVersionBadge('4'),
      'errorOpeningForm': s.errorOpeningForm('the reason'),
      'lastSyncAt': s.lastSyncAt('5 minutes ago'),
    }, {
      'cellError': '12 · Has an error',
      'fieldWarning': 'Warning: Too many',
      'weekOfYear': '2026, week 07',
      'weekOfYearPicker': 'Week 7 of 2026',
      'dateOfBirthIs': 'Date of birth: Jan 5, 2020',
      'editRowTitle': 'Edit: Members',
      'deleteCount': 'Delete (3)',
      'appVersionLine': '6.2.0 (64)',
      'formVersionBadge': 'v4',
      'errorOpeningForm': 'The form could not be opened: the reason',
      'lastSyncAt': 'Last sync: 5 minutes ago',
    });
  });

  for (final (locale, team, seven) in [
    (const Locale('ar'), 'الفريق', 'الفريق ${lri}7$pdi'),
    (const Locale('en'), 'Team', 'Team 7'),
  ]) {
    test(
        '${locale.languageCode}: a team is named by its code, the bare word '
        'when it has none', () async {
      await S.load(locale);
      expect([
        teamLabelOf('7'),
        teamLabelOf(' 7 '),
        teamLabelOf(null),
        teamLabelOf(''),
      ], [
        seven,
        seven,
        team,
        team
      ]);
    });
  }

  for (final (locale, names) in [
    (
      const Locale('ar'),
      [
        'الأساسي',
        'نيلي',
        'أزرق',
        'أزرق مخضر',
        'أخضر',
        'أصفر',
        'برتقالي',
        'برتقالي داكن',
      ],
    ),
    (
      const Locale('en'),
      [
        'Default',
        'Indigo',
        'Blue',
        'Teal',
        'Green',
        'Yellow',
        'Orange',
        'Deep orange',
      ],
    ),
  ]) {
    test(
        '${locale.languageCode}: every colour seed has a name in words, '
        'never its key', () async {
      await S.load(locale);
      expect([
        for (final seed in ColorSeed.values) S.current.colorSeedName(seed.name)
      ], names);
    });
  }
}
