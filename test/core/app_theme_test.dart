import 'package:datarunmobile/core/main_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';

/// The app's theme as `main.dart` builds it, in the light and the dark
/// theme of every colour seed a person can pick:
/// every surface (the page, dialogs, sheets, the drawer, cards, bars and
/// the inputs' fill) is a colour of the app's own scheme, never Material's
/// purple baseline.
void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
        'every surface of the ${brightness.name} theme is a colour of the '
        'app\'s scheme, for every seed', (tester) async {
      final failures = <String>[];
      for (final seed in ColorSeed.values) {
        final theme = appTheme(brightness: brightness, seed: seed);
        final cs = theme.colorScheme;
        final roles = _roles(cs);
        void check(String what, Color? color) {
          if (color == null || !roles.contains(color)) {
            failures.add('${seed.name}: $what is ${_hex(color)}, not in the '
                'scheme (its surface ${_hex(cs.surface)})');
          }
        }

        check('the scaffold', theme.scaffoldBackgroundColor);
        check('the canvas', theme.canvasColor);
        check('the card colour', theme.cardColor);
        check('the selected table header', theme.secondaryHeaderColor);

        await _pumpGallery(tester, theme);
        check('the page as painted',
            _materialOf(tester, find.byKey(const ValueKey('body-text'))));
        check('the bar as painted',
            _materialOf(tester, find.byKey(const ValueKey('bar-title'))));
        check('a card as painted',
            _materialOf(tester, find.byKey(const ValueKey('card-title'))));
        check('an input\'s fill', _inputFill(tester, 'labelled'));

        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        check('the drawer',
            _materialOf(tester, find.byKey(const ValueKey('drawer-text'))));
        Navigator.of(tester.element(find.byKey(const ValueKey('drawer-text'))))
            .pop();
        await tester.pumpAndSettle();

        await _openDialog(tester);
        check('a dialog',
            _materialOf(tester, find.byKey(const ValueKey('dialog-text'))));
        await _close(tester, 'dialog-text');

        await _openSheet(tester);
        check('a sheet',
            _materialOf(tester, find.byKey(const ValueKey('sheet-text'))));
        await _close(tester, 'sheet-text');
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }
}

/// A screen of the main components, each found by its key.
Future<void> _pumpGallery(WidgetTester tester, ThemeData theme) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(360, 1400) * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: theme,
    home: DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('A title', key: ValueKey('bar-title')),
            actions: [
              IconButton(
                  icon: const Icon(Icons.search, key: ValueKey('bar-action')),
                  onPressed: () {}),
            ],
            bottom: const TabBar(tabs: [
              Tab(icon: Icon(Icons.person), text: 'Tab one'),
              Tab(icon: Icon(Icons.sync), text: 'Tab two'),
            ]),
          ),
          drawer: const Drawer(
            child: SafeArea(
              child: ListTile(
                leading: Icon(Icons.settings, key: ValueKey('drawer-icon')),
                title: Text('A drawer item', key: ValueKey('drawer-text')),
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton(
              onPressed: () {}, child: const Icon(Icons.add)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Some text', key: ValueKey('body-text')),
              const Icon(Icons.info, key: ValueKey('body-icon')),
              Row(children: [
                IconButton(
                    icon:
                        const Icon(Icons.edit, key: ValueKey('icon-standard')),
                    onPressed: () {}),
                IconButton.filled(
                    icon: const Icon(Icons.edit, key: ValueKey('icon-filled')),
                    onPressed: () {}),
                IconButton.filledTonal(
                    icon: const Icon(Icons.edit, key: ValueKey('icon-tonal')),
                    onPressed: () {}),
                IconButton.outlined(
                    icon:
                        const Icon(Icons.edit, key: ValueKey('icon-outlined')),
                    onPressed: () {}),
              ]),
              const Card(
                child: ListTile(
                  leading:
                      Icon(Icons.person_outline, key: ValueKey('card-icon')),
                  title: Text('A card', key: ValueKey('card-title')),
                  subtitle: Text('Its line', key: ValueKey('card-subtitle')),
                ),
              ),
              TextField(
                key: const ValueKey('labelled'),
                controller: TextEditingController(text: 'Typed value'),
                decoration: const InputDecoration(
                  labelText: 'A label',
                  helperText: 'A helper',
                  prefixIcon: Icon(Icons.search, key: ValueKey('input-icon')),
                ),
              ),
              const SizedBox(height: 8),
              const TextField(decoration: InputDecoration(hintText: 'A hint')),
              TextButton(
                  onPressed: () {},
                  child: const Text('Text', key: ValueKey('text-button'))),
              OutlinedButton(
                  onPressed: () {},
                  child:
                      const Text('Outlined', key: ValueKey('outlined-button'))),
              ElevatedButton(
                  onPressed: () {},
                  child:
                      const Text('Elevated', key: ValueKey('elevated-button'))),
              FilledButton(
                  onPressed: () {},
                  child: const Text('Filled', key: ValueKey('filled-button'))),
              TextButton(
                key: const ValueKey('open-dialog'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => const AlertDialog(
                    icon:
                        Icon(Icons.info_outline, key: ValueKey('dialog-icon')),
                    content: Text('A dialog', key: ValueKey('dialog-text')),
                  ),
                ),
                child: const Text('Dialog'),
              ),
              TextButton(
                key: const ValueKey('open-sheet'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (context) => const ListTile(
                    leading: Icon(Icons.check, key: ValueKey('sheet-icon')),
                    title: Text('A sheet', key: ValueKey('sheet-text')),
                  ),
                ),
                child: const Text('Sheet'),
              ),
            ],
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('open-dialog')));
  await tester.tap(find.byKey(const ValueKey('open-dialog')));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const ValueKey('open-sheet')));
  await tester.tap(find.byKey(const ValueKey('open-sheet')));
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester, String key) async {
  Navigator.of(tester.element(find.byKey(ValueKey(key)))).pop();
  await tester.pumpAndSettle();
}

/// The Material [finder] is painted on, before any elevation tint.
Color? _materialOf(WidgetTester tester, Finder finder) {
  Color? color;
  tester.element(finder.first).visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Material && widget.type != MaterialType.transparency) {
      color = widget.color ?? Theme.of(element).canvasColor;
      return false;
    }
    return true;
  });
  return color;
}

/// The fill of the input keyed [key], as its decorator paints it.
Color? _inputFill(WidgetTester tester, String key) {
  final decorator = tester.widget<InputDecorator>(find.descendant(
      of: find.byKey(ValueKey(key)), matching: find.byType(InputDecorator)));
  final decoration = decorator.decoration;
  if (decoration.filled != true) return null;
  return decoration.fillColor ??
      Theme.of(tester.element(find.byKey(ValueKey(key))))
          .colorScheme
          .surfaceContainerHighest;
}

/// Every colour role of [cs].
Set<Color> _roles(ColorScheme cs) => {
      cs.primary,
      cs.onPrimary,
      cs.primaryContainer,
      cs.onPrimaryContainer,
      cs.primaryFixed,
      cs.primaryFixedDim,
      cs.secondary,
      cs.onSecondary,
      cs.secondaryContainer,
      cs.onSecondaryContainer,
      cs.secondaryFixed,
      cs.secondaryFixedDim,
      cs.tertiary,
      cs.tertiaryContainer,
      cs.surface,
      cs.surfaceDim,
      cs.surfaceBright,
      cs.surfaceContainerLowest,
      cs.surfaceContainerLow,
      cs.surfaceContainer,
      cs.surfaceContainerHigh,
      cs.surfaceContainerHighest,
      cs.inverseSurface,
      cs.errorContainer,
    };

String _hex(Color? color) => color == null
    ? 'none'
    : '#${color.toARGB32().toRadixString(16).padLeft(8, '0')}';
