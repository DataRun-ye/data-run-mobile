import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app's texts name no activity's own concepts: DataRun hosts many
/// activities, and a place is not always a village (it can be a
/// warehouse, a district, a governorate), nor a list entry a house. Each
/// text a person reads says «المكان», «القائمة» or «إدخال» instead.
///
/// The two texts that name the organisation behind the app (the login
/// header and the about page) are its name, not an activity's concept.
void main() {
  const organisationNames = {'nmcpYemen', 'developer'};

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
}
