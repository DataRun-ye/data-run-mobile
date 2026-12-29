import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app's texts name no activity's own concepts: DataRun hosts many
/// activities, and a place is not always a village (it can be a
/// warehouse, a district, a governorate), nor a list entry a house. Each
/// text a person reads says «المكان», «القائمة» or «عنصر» instead. A
/// record is «سجل»; «إدخال» means entering data («يوم الإدخال»), never a
/// list entry.
///
/// The text that names the organisation behind the app (the login header
/// and the About card) is its name, not an activity's concept.
void main() {
  const organisationNames = {'nmcpYemen'};

  /// Words of one activity or another, in Arabic and English.
  final activityWords = RegExp(
    r'منزل|منازل|قري|ناموس|مبيد|بعوض|ملاريا|'
    r'\bhouse|\bhousehold|\bvillage|\bitns?\b|\bnets?\b|\bspray|'
    r'\bwarehouse|\bmalaria|\bmosquito',
    caseSensitive: false,
  );

  for (final language in ['ar', 'en']) {
    test('every $language text is free of an activity\'s own words', () {
      final texts = (jsonDecode(
              File('lib/l10n/intl_$language.arb').readAsStringSync())
          as Map<String, dynamic>);
      final found = {
        for (final MapEntry(key: key, value: text) in texts.entries)
          if (!key.startsWith('@') &&
              !organisationNames.contains(key) &&
              text is String &&
              activityWords.hasMatch(text))
            key: text,
      };
      expect(found, isEmpty);
    });
  }

  test(
      'one word per thing, the UI glossary\'s (09-production-boundaries): no '
      'text names a place, a form, records or the sync otherwise', () {
    const strays = {
      'ar': ['وحدات تنظيمية', 'وحدة تنظيمية', 'النماذج', 'مدخلات', 'الكيان',
          'التحديث الآن', 'النموذج', 'المهام', 'مهمة', 'الخادم',
          'الموبايل', 'تقسيم', 'يُقسَّم', 'الدعم', 'بالمسؤول', 'المشرف'],
      'en': ['Organisation Unit', 'Form Templates', 'Saved Instances',
          'Entity', 'Sync Now', 'ssignment', 'Split', 'split',
          'Administrator'],
    };
    for (final MapEntry(key: language, value: words) in strays.entries) {
      final texts = (jsonDecode(
              File('lib/l10n/intl_$language.arb').readAsStringSync())
          as Map<String, dynamic>);
      expect({
        for (final MapEntry(key: key, value: text) in texts.entries)
          if (!key.startsWith('@') &&
              text is String &&
              words.any(text.contains))
            key: text,
      }, isEmpty, reason: language);
    }
  });

  test(
      'a record the server answers about is «هذا السجل», never «هذه '
      'الاستمارة»: a form is what it was made with', () {
    final ar = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    const aboutARecord = [
      'submissionRejected',
      'submissionFormMissing',
      'submissionTeamMissing',
      'submissionTeamUnavailable',
      'submissionTeamAccessDenied',
      'submissionFormVersionConflict',
      'submissionNotFound',
    ];
    expect({
      for (final key in aboutARecord)
        if (!(ar[key] as String).contains('هذا السجل') ||
            (ar[key] as String).contains('هذه الاستمارة'))
          key: ar[key],
    }, isEmpty);
  });

  test('the phone is «الهاتف»: no text calls it «الجهاز»', () {
    // The texts a build that is no phone shows (a desktop build, which
    // cannot scan or share a file).
    const notAPhone = {'scanningIsUnsupportedOnThisDevice', 'shareUnavailable'};
    final texts = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    expect({
      for (final MapEntry(key: key, value: text) in texts.entries)
        if (!key.startsWith('@') &&
            !notAPhone.contains(key) &&
            text is String &&
            text.contains(RegExp('الجهاز|الأجهزة|جهاز')))
          key: text,
    }, isEmpty);
  });

  test('a list entry is never «إدخال»: the word means entering data', () {
    // The texts where «إدخال» is entering a value, or the day it was
    // entered.
    const entering = {
      'pleaseEnterAValidEmailAddress',
      'enterAValidNumber',
      'atLeastErrorItemMustBeProvided',
      'fullNameIsRequired',
      'pleaseUseLettersOnly',
      'entryDay',
      // How a scanned row's code was entered: scanned or typed.
      'scanEntryMethod',
    };
    final texts = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    expect({
      for (final MapEntry(key: key, value: text) in texts.entries)
        if (!key.startsWith('@') &&
            !entering.contains(key) &&
            text is String &&
            text.contains('إدخال'))
          key: text,
    }, isEmpty);
  });

  test(
      'every message that blocks a change of a record\'s place names the next '
      'step, in both languages', () {
    final ar = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    final en = (jsonDecode(File('lib/l10n/intl_en.arb').readAsStringSync())
        as Map<String, dynamic>);
    for (final (key, arStep, enStep) in [
      ('placementNotAllowed', 'اطلب من مشرفك', 'ask your supervisor'),
      ('placementUnreadable', 'زامن', 'Sync'),
      ('placementNotOffered', 'اختر مكانًا آخر', 'Choose another place'),
      // No advice to remove what the record holds (owner, item A): what
      // cannot go stays, and a record of another place is the
      // supervisor's to correct.
      ('placementListEntries', 'اطلب من مشرفك', 'ask your supervisor'),
      ('placementSharedEntries', 'أزله من أحدهما', 'remove it from one'),
      (
        'placementSharedEntriesRows',
        'خذ معه الصفوف التي تستعمله',
        'take the rows that use it along',
      ),
      ('placeCheckNoList', 'زامن أولًا', 'sync first'),
      ('placementListChanged', 'حاول مرة أخرى', 'Try again'),
      ('placementRowsVisibility', 'انقل السجل كله', 'Move the whole record'),
    ]) {
      expect(ar[key], contains(arStep), reason: key);
      expect(en[key], contains(enStep), reason: key);
    }
    // Inside «نقل», nothing advises removing entries from the record first.
    for (final MapEntry(:key, :value) in ar.entries) {
      if (key.startsWith('placement') && value is String) {
        expect(value, isNot(contains('أزلها من السجل')), reason: key);
      }
    }
    for (final MapEntry(:key, :value) in en.entries) {
      if (key.startsWith('placement') && value is String) {
        expect(value, isNot(contains('Remove them from the record')),
            reason: key);
      }
    }
  });

  test(
      'a form that cannot open, or a save that cannot check what it would '
      'delete, names the next step, in both languages', () {
    final ar = (jsonDecode(File('lib/l10n/intl_ar.arb').readAsStringSync())
        as Map<String, dynamic>);
    final en = (jsonDecode(File('lib/l10n/intl_en.arb').readAsStringSync())
        as Map<String, dynamic>);
    for (final (key, arStep, enStep) in [
      ('openingFormFailed', 'ارجع، ثم حاول مرة أخرى', 'Go back, then try'),
      (
        'hiddenCheckFailedBody',
        'اخرج دون حفظ ثم افتح السجل',
        'Leave without saving, then open',
      ),
    ]) {
      expect(ar[key], contains(arStep), reason: key);
      expect(en[key], contains(enStep), reason: key);
    }
  });
}
