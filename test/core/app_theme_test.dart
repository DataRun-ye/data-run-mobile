import 'package:data_table_2/data_table_2.dart';
import 'package:datarunmobile/core/main_constants.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_theme.dart';
import '../support/checkbox_paint.dart';

/// The app's theme as `main.dart` builds it, in the light and the dark
/// theme of every colour seed a person can pick:
/// - every surface (the page, dialogs, sheets, the drawer, cards, bars and
///   the inputs' fill) is a colour of the app's own scheme, never Material's
///   purple baseline;
/// - the main components paint their text at 4.5:1 or more, and their
///   icons and boundaries at 3:1 or more, on what they are painted on
///   (WCAG 2 AA);
/// - a table's checkboxes (data_table_2 paints them in a theme of its own)
///   are the scheme's, ticked and not, at 3:1 or more;
/// - the status bar's icons, over the bar (the app is drawn edge to edge),
///   read 3:1 or more on it.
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

    testWidgets(
        'the ${brightness.name} theme paints text at 4.5:1 and icons and '
        'boundaries at 3:1 or more, for every seed', (tester) async {
      final failures = <String>[];
      for (final seed in ColorSeed.values) {
        final theme = appTheme(brightness: brightness, seed: seed);
        final cs = theme.colorScheme;
        void measure(String what, Color fore, Color back, double ratio) {
          final painted = contrastRatio(Color.alphaBlend(fore, back), back);
          if (painted < ratio) {
            failures.add('${seed.name}: $what '
                '${painted.toStringAsFixed(2)}:1 (< $ratio)');
          }
        }

        void text(String what, Finder finder) => measure(what,
            _foreground(tester, finder), _background(tester, finder), 4.5);
        void icon(String what, Finder finder) => measure(
            what, _foreground(tester, finder), _background(tester, finder), 3);

        await _pumpGallery(tester, theme);
        final page = theme.scaffoldBackgroundColor;
        text('the page\'s text', find.byKey(const ValueKey('body-text')));
        icon('a plain icon', find.byKey(const ValueKey('body-icon')));
        text('the bar\'s title', find.byKey(const ValueKey('bar-title')));
        // The bar runs under the status bar: its clock, signal and battery
        // are drawn in the brightness the bar asks for.
        final status = tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(find.descendant(
                of: find.byType(AppBar),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)))
            .value;
        measure(
            'the status bar\'s icons',
            status.statusBarIconBrightness == Brightness.light
                ? Colors.white
                : Colors.black,
            _materialOf(tester, find.byKey(const ValueKey('bar-title')))!,
            3);
        icon('the bar\'s drawer icon', find.byIcon(Icons.segment));
        icon('the bar\'s action', find.byKey(const ValueKey('bar-action')));
        text('a selected tab', find.text('Tab one'));
        text('a tab not selected', find.text('Tab two'));
        icon('a selected tab\'s icon', find.byIcon(Icons.person));
        icon('the icon of a tab not selected', find.byIcon(Icons.sync));
        measure('the tab indicator', _tabIndicator(tester),
            _background(tester, find.text('Tab one')), 3);
        text('a card\'s title', find.byKey(const ValueKey('card-title')));
        text('a card\'s subtitle', find.byKey(const ValueKey('card-subtitle')));
        icon('a card\'s icon', find.byKey(const ValueKey('card-icon')));
        for (final kind in ['standard', 'filled', 'tonal', 'outlined']) {
          icon('an icon button ($kind)', find.byKey(ValueKey('icon-$kind')));
        }
        icon('the floating button\'s icon', find.byIcon(Icons.add));
        text('a text button', find.byKey(const ValueKey('text-button')));
        text('an outlined button',
            find.byKey(const ValueKey('outlined-button')));
        text('an elevated button',
            find.byKey(const ValueKey('elevated-button')));
        text('a filled button', find.byKey(const ValueKey('filled-button')));
        text('an input\'s value', find.text('Typed value'));
        text('an input\'s label', find.text('A label'));
        text('an input\'s helper', find.text('A helper'));
        text('an input\'s hint', find.text('A hint'));
        icon('an input\'s icon', find.byKey(const ValueKey('input-icon')));
        final fill = _inputFill(tester, 'labelled')!;
        final border =
            theme.inputDecorationTheme.enabledBorder?.borderSide.color ??
                cs.outline;
        measure('an input\'s border on the page', border, page, 3);
        measure('an input\'s border on its fill', border, fill, 3);
        final outline =
            theme.outlinedButtonTheme.style?.side?.resolve(const {})?.color ??
                cs.outline;
        measure('an outlined button\'s border', outline, page, 3);

        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        text('the drawer\'s text', find.byKey(const ValueKey('drawer-text')));
        icon('the drawer\'s icon', find.byKey(const ValueKey('drawer-icon')));
        Navigator.of(tester.element(find.byKey(const ValueKey('drawer-text'))))
            .pop();
        await tester.pumpAndSettle();

        await _openDialog(tester);
        text('a dialog\'s text', find.byKey(const ValueKey('dialog-text')));
        icon('a dialog\'s icon', find.byKey(const ValueKey('dialog-icon')));
        await _close(tester, 'dialog-text');

        await _openSheet(tester);
        text('a sheet\'s text', find.byKey(const ValueKey('sheet-text')));
        icon('a sheet\'s icon', find.byKey(const ValueKey('sheet-icon')));
        await _close(tester, 'sheet-text');
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets(
        'a table\'s checkbox, ticked and not, is painted in the scheme of '
        'the ${brightness.name} theme at 3:1 or more, for every seed',
        (tester) async {
      final failures = <String>[];
      for (final seed in ColorSeed.values) {
        final theme = appTheme(brightness: brightness, seed: seed);
        final cs = theme.colorScheme;
        final colours = {
          ..._roles(cs),
          cs.onSurface,
          cs.onSurfaceVariant,
          cs.outline,
        };
        await _pumpTable(tester, theme);
        final boxes = find.byType(Checkbox);
        expect(boxes, findsNWidgets(3),
            reason: 'the heading\'s and two rows\'');
        for (final (what, index, ticked) in [
          ('the heading\'s', 0, false),
          ('a ticked row\'s', 1, true),
          ('a row\'s not ticked', 2, false),
        ]) {
          final box = boxes.at(index);
          final paint = checkboxPaint(tester, box);
          final back = _background(tester, box);
          final mark = ticked ? paint.fill : paint.side;
          if (!colours.contains(mark)) {
            failures.add('${seed.name}: $what box is ${_hex(mark)}, not in '
                'the scheme');
          }
          final ratio = contrastRatio(Color.alphaBlend(mark, back), back);
          if (ratio < 3) {
            failures.add('${seed.name}: $what box '
                '${ratio.toStringAsFixed(2)}:1 (< 3)');
          }
          if (ticked) {
            final check = contrastRatio(paint.check, paint.fill);
            if (check < 3) {
              failures.add('${seed.name}: $what tick '
                  '${check.toStringAsFixed(2)}:1 (< 3)');
            }
          }
        }
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  testWidgets(
      'the bar\'s drawer icon is drawn in the bar\'s colour, as its actions, '
      'one weight on one bar', (tester) async {
    for (final brightness in Brightness.values) {
      for (final seed in ColorSeed.values) {
        await _pumpGallery(
            tester, appTheme(brightness: brightness, seed: seed));
        expect(_foreground(tester, find.byIcon(Icons.segment)),
            _foreground(tester, find.byKey(const ValueKey('bar-action'))),
            reason: '${brightness.name} ${seed.name}');
      }
    }
  });

  testWidgets(
      'a filled and a tonal icon button paint their icon in their own "on" '
      'colour, and plain icons in onSurfaceVariant', (tester) async {
    for (final brightness in Brightness.values) {
      for (final seed in ColorSeed.values) {
        final theme = appTheme(brightness: brightness, seed: seed);
        final cs = theme.colorScheme;
        await _pumpGallery(tester, theme);
        final reason = '${brightness.name} ${seed.name}';
        expect(_foreground(tester, find.byKey(const ValueKey('icon-filled'))),
            cs.onPrimary,
            reason: reason);
        expect(_foreground(tester, find.byKey(const ValueKey('icon-tonal'))),
            cs.onSecondaryContainer,
            reason: reason);
        expect(_foreground(tester, find.byKey(const ValueKey('body-icon'))),
            cs.onSurfaceVariant,
            reason: reason);
      }
    }
  });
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

/// A table of the package the app's tables use (data_table_2), its
/// checkboxes themed as the records table themes them: a heading and two
/// rows, the first ticked.
Future<void> _pumpTable(WidgetTester tester, ThemeData theme) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(360, 640) * 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: theme,
    home: Builder(
      builder: (context) => Scaffold(
        body: DataTable2(
          headingCheckboxTheme: Theme.of(context).checkboxTheme,
          datarowCheckboxTheme: Theme.of(context).checkboxTheme,
          columns: const [DataColumn2(label: Text('A column'))],
          rows: [
            for (final ticked in [true, false])
              DataRow2(
                selected: ticked,
                onSelectChanged: (_) {},
                cells: const [DataCell(Text('A cell'))],
              ),
          ],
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

/// The colour [finder]'s text or icon is drawn in: its paragraph's.
Color _foreground(WidgetTester tester, Finder finder) {
  if (tester.widget(finder.first) case EditableText field) {
    return field.style.color!;
  }
  final paragraph = find.descendant(
      of: finder, matching: find.byType(RichText), matchRoot: true);
  final style = tester.widget<RichText>(paragraph.first).text.style;
  return style!.color!;
}

/// What [finder] is painted on: the nearest coloured layer under it, with
/// any translucent layers above that one laid over it, and a Material's
/// elevation tint where it has one.
Color _background(WidgetTester tester, Finder finder) {
  final layers = <Color>[];
  tester.element(finder.first).visitAncestorElements((element) {
    final color = _layerColor(element);
    if (color == null) return true;
    layers.add(color);
    return color.a < 1;
  });
  var painted = layers.removeLast();
  for (final layer in layers.reversed) {
    painted = Color.alphaBlend(layer, painted);
  }
  return painted;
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

/// The colour of the selected tab's indicator.
Color _tabIndicator(WidgetTester tester) {
  final context = tester.element(find.byType(TabBar));
  final tabBar = TabBarTheme.of(context);
  return tabBar.indicatorColor ??
      (tabBar.indicator as UnderlineTabIndicator?)?.borderSide.color ??
      Theme.of(context).colorScheme.primary;
}

Color? _layerColor(Element element) {
  final widget = element.widget;
  if (widget is Material) {
    if (widget.type == MaterialType.transparency) return null;
    final color = widget.color ??
        switch (widget.type) {
          MaterialType.canvas => Theme.of(element).canvasColor,
          MaterialType.card => Theme.of(element).cardColor,
          _ => null,
        };
    if (color == null) return null;
    final tint = widget.surfaceTintColor;
    return tint == null
        ? color
        : ElevationOverlay.applySurfaceTint(color, tint, widget.elevation);
  }
  if (widget is ColoredBox) return widget.color;
  if (widget is InputDecorator && widget.decoration.filled == true) {
    return widget.decoration.fillColor ??
        Theme.of(element).colorScheme.surfaceContainerHighest;
  }
  if (widget is DecoratedBox) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) return decoration.color;
  }
  return null;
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
