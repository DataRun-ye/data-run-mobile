import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/features/data_instance/presentation/record_place_actions.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// How a block's list entries are named in the person's language. Every
/// name is invented.
void main() {
  for (final (locale, separator) in [('en', ', '), ('ar', '، ')]) {
    test('in $locale, names joined by the language\'s list separator; '
        'entries not on the phone counted in words', () async {
      await S.load(Locale(locale));
      final text = placementBlockText(const PlacementBlock(
        PlacementBlockKind.placeListEntries,
        names: ['First Name', 'Second Name'],
        notOnPhone: 2,
      ));
      expect(
          text,
          S.current.placementListEntries([
            'First Name',
            'Second Name',
            S.current.placementEntriesNotOnPhone(2),
          ].join(separator)));
      expect(text, isNot(contains(locale == 'en' ? '،' : ', ')));
    });
  }

  test('more than three names: the first three and an ellipsis', () async {
    await S.load(const Locale('en'));
    final text = placementBlockText(const PlacementBlock(
      PlacementBlockKind.sharedEntries,
      names: ['A1', 'B2', 'C3', 'D4'],
    ));
    expect(text, S.current.placementSharedEntries('A1, B2, C3…'));
  });
}
