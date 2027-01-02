import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/user_session/preference.provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The theme's seed, as `main.dart` reads it: blue for a person who never
/// picked one; their own pick, stored as its index, kept.
void main() {
  Future<ColorSeed> seedWith(Map<String, Object> stored) async {
    await appLocator.reset();
    SharedPreferences.setMockInitialValues(stored);
    appLocator.registerSingleton<SharedPreferences>(
        await SharedPreferences.getInstance());
    final container = ProviderContainer();
    addTearDown(() async {
      container.dispose();
      await appLocator.reset();
    });
    return ColorSeed
        .values[container.read(preferenceProvider(Preference.colorSeed)) as int];
  }

  test('with no seed stored, the theme is blue', () async {
    expect(await seedWith({}), ColorSeed.blue);
  });

  test('a stored pick is kept, yellow included (the old default)', () async {
    for (final seed in ColorSeed.values) {
      expect(await seedWith({Preference.colorSeed.key: seed.index}), seed);
    }
  });

  test('picking a seed stores it and the theme follows', () async {
    await seedWith({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container
        .read(preferenceProvider(Preference.colorSeed).notifier)
        .update(ColorSeed.teal.index);
    expect(
        appLocator<SharedPreferences>().getInt(Preference.colorSeed.key),
        ColorSeed.teal.index);
    expect(container.read(preferenceProvider(Preference.colorSeed)),
        ColorSeed.teal.index);
  });

  test('the stored indexes stay where they were: blue 2, yellow 5', () {
    // A person's pick is stored as the index; reordering ColorSeed would
    // silently change every stored pick.
    expect(ColorSeed.values.map((s) => s.name), [
      'baseColor',
      'indigo',
      'blue',
      'teal',
      'green',
      'yellow',
      'orange',
      'deepOrange',
    ]);
  });
}
