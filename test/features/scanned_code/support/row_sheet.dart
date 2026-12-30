/// A scanned row's sheet (scan-flow design S7) as the person sees it,
/// opened over a page as the scan screen opens it on a tap of the row
/// ([ScannedRowSheet.open]), on the accepted receipt proposal's form, in
/// real fonts: where each part stands depends on the heights a phone's
/// fonts give them. Every code here is invented.
library;

import 'dart:math' as math;

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider_impl.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_row_sheet.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../../support/app_theme.dart';
import '../../../support/real_fonts.dart';
import 'receipt_form.dart';

const ar = Locale('ar');
const en = Locale('en');

/// A 360 x 640 dp phone less its bars.
const smallWindow = Size(360, 568);

/// A 360 x 640 dp phone, its bars included ([threeButtonBars]).
const phoneWindow = Size(360, 640);

/// A phone's status bar, 24 dp, and its 3-button navigation bar, 48 dp, in
/// dp: the view's padding that the app draws under but must not put a
/// control in.
const threeButtonBars = EdgeInsets.only(top: 24, bottom: 48);

/// A window shorter than a phone's: a split screen, a desktop window.
const shortWindow = Size(360, 200);

/// [text] isolated left to right, as the sheet shows codes and numbers.
String isolated(Object text) => '\u2066$text\u2069';

/// A row as its sheet shows it: what the tests call it, the row, its
/// headline in ar and in en, and the last of its details, over the actions.
typedef SheetRow = ({
  String name,
  Map<String, Object?> row,
  Map<Locale, String> headline,
  Finder last,
});

/// Bale 3, counted 50; the last of its details is the count.
final bale = (
  name: 'a bale\'s sheet',
  row: receiptRow('b3', baleWith(sscc(3)), 50),
  headline: {
    ar: 'بندل ${isolated('…\u20600034')}',
    en: 'Bale ${isolated('…\u20600034')}',
  },
  last: find.byKey(ScannedRowSheet.countKey),
);

/// Net 1, of serial 032561AD01; a net has no count, and the last of its
/// details is its code ([netCode]).
final net = (
  name: 'a net\'s sheet',
  row: receiptRow('n1', netWith('032561AD01'), 1),
  headline: {
    ar: 'ناموسية ${isolated('…\u20601AD01')}',
    en: 'Net ${isolated('…\u20601AD01')}',
  },
  last: find.text(netCode),
);

/// A net's code as its sheet shows it, the last of its details.
const netCode = '\u200B(01)06973325391877\u200B(10)YE522545'
    '\u200B(11)251200\u200B(21)032561AD01';

/// Each test of the file a sheet's world of its own: the app's words in
/// ar, its fonts, a database in memory and the form's hints.
void setUpRowSheets() {
  setUpAll(() async {
    Intl.defaultLocale = 'ar';
    await S.load(ar);
    await loadRealFonts();
  });
  tearDownAll(() => Intl.defaultLocale = null);

  setUp(() async {
    await appLocator.reset();
    appLocator
      ..registerSingleton<AppDatabase>(
          AppDatabase(executor: NativeDatabase.memory(), userId: 'row-sheet'))
      ..registerSingleton<HintProvider>(const HintProviderImpl());
  });

  tearDown(() async {
    if (appLocator.isRegistered<FormInstance>()) {
      appLocator<FormInstance>().dispose();
    }
    await appLocator<AppDatabase>().close();
    await appLocator.reset();
  });
}

/// Opens [row]'s sheet in [locale] at [scaler], or at the text size
/// [scaling] gives, on [window], under the system [bars], with a keyboard
/// [keyboard] dp high already up, measured from the window's foot (over
/// the navigation bar, as Android's keyboard is). Returns once it has
/// opened, or, where [settle] is false, as soon as the row is tapped.
Future<Finder> openRowSheet(
  WidgetTester tester,
  SheetRow row, {
  Locale locale = ar,
  TextScaler scaler = TextScaler.noScaling,
  ValueListenable<TextScaler>? scaling,
  Size window = smallWindow,
  EdgeInsets bars = EdgeInsets.zero,
  double keyboard = 0,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = window * 3;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  // The bars as the engine reports them: the view padding whole, and the
  // padding less what the keyboard covers (MediaQueryData's documentation,
  // media_query.dart L157-L162).
  tester.view.viewPadding =
      FakeViewPadding(top: bars.top * 3, bottom: bars.bottom * 3);
  tester.view.padding = FakeViewPadding(
      top: bars.top * 3, bottom: math.max(0, bars.bottom - keyboard) * 3);
  addTearDown(tester.view.reset);
  if (locale != ar) {
    Intl.defaultLocale = locale.languageCode;
    addTearDown(() async {
      Intl.defaultLocale = 'ar';
      await S.load(ar);
    });
  }
  final db = appLocator<AppDatabase>();
  final receipt =
      (await tester.runAsync(() => openReceipt(db, rows: [row.row])))!;
  final rows = ScannedRows.of(receipt.instance, receipt.transactions)!;
  addTearDown(rows.dispose);
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    theme: withRealFonts(appTheme()),
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: S.delegate.supportedLocales,
    builder: (context, child) {
      Widget scaled(TextScaler textScaler) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          );
      // A text size the test changes, as the phone's settings do.
      if (scaling != null) {
        return ValueListenableBuilder(
            valueListenable: scaling,
            builder: (context, textScaler, _) => scaled(textScaler));
      }
      return scaled(scaler);
    },
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () {
              final texts = CodeTexts(
                  ScanWords(rows.settings, locale.languageCode, S.of(context)));
              final shown = rows.rows.single;
              ScannedRowSheet.open(context,
                  rows: rows,
                  row: shown,
                  texts: texts,
                  headline: texts.headline(rows.valueOf(shown)!));
            },
            child: const Text('the row'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('the row'));
  if (settle) await tester.pumpAndSettle();
  return find.byType(ScannedRowSheet);
}

/// A sheet's parts, found by their words.
typedef RowSheetParts = ({
  Finder headline,
  Finder close,
  Finder delete,
  Finder save,
  Finder count,
  Finder batch,
});

/// [row]'s sheet's parts, by their words in [locale], the count by its key.
RowSheetParts rowSheetParts(SheetRow row, Locale locale) => (
      headline: find.text(row.headline[locale]!),
      close: find.byTooltip(locale == en ? 'Close' : 'إغلاق'),
      delete: find.text(locale == en ? 'Delete row' : 'حذف الصف'),
      save: find.text(locale == en ? 'Save' : 'حفظ'),
      count: find.byKey(ScannedRowSheet.countKey),
      batch: find.text(isolated('YE522545')),
    );

/// What scrolls with the details: the header, the actions, either or both.
typedef Scrolling = ({bool header, bool actions});

/// A mouse's wheel turned [by] dp over [at], and the frames to rest.
Future<void> wheel(WidgetTester tester, Offset at, double by) async {
  final mouse = TestPointer(40, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(mouse.addPointer(location: at));
  await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
  await tester.pumpAndSettle();
  await tester.sendEventToBinding(mouse.removePointer());
}

/// What scrolls with the details, as the person finds it: the details
/// turned by a mouse's wheel 8 dp, over [grip], a part of them in view
/// (the other way where they are at their end), and back. A part that
/// moves as [grip] does scrolls with them; one that stays put stays. Where
/// the details do not move either way (nothing overflows), null: nothing
/// shows what would scroll with them.
Future<Scrolling?> whatScrolls(WidgetTester tester, Finder grip,
    {required Finder header, required Finder actions}) async {
  // Over the details in view: between the header and the actions, in the
  // sheet above the keyboard; where the header or the actions fill the
  // sheet (they scroll), anywhere in it.
  Offset over() {
    final sheet = tester.getRect(find.byType(ScannedRowSheet));
    final foot = sheet.bottom -
        tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
    final top = math.max(sheet.top, tester.getRect(header).bottom);
    final bottom = math.min(foot, tester.getRect(actions).top);
    return Offset(sheet.center.dx,
        top < bottom ? (top + bottom) / 2 : (sheet.top + foot) / 2);
  }

  Future<void> turn(double by) => wheel(tester, over(), by);

  double top(Finder part) => tester.getRect(part).top;
  final before = (grip: top(grip), header: top(header), actions: top(actions));
  await turn(8);
  if (_near(top(grip), before.grip)) await turn(-8);
  final moved = top(grip) - before.grip;
  if (_near(moved, 0)) return null;
  final result = (
    header: _near(top(header) - before.header, moved),
    actions: _near(top(actions) - before.actions, moved),
  );
  await turn(moved);
  return result;
}

/// [scrolls] in words.
String said(Scrolling? scrolls) => switch (scrolls) {
      null => 'nothing overflows',
      (:final header, :final actions) => [
          'the headline ${header ? 'scrolls' : 'stays'}',
          'the actions ${actions ? 'scroll' : 'stay'}',
        ].join(', '),
    };

/// Whether [part] holds the input focus: the focused node is its own, or
/// one inside it, or the one it is in.
bool focusedOn(Finder part) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  final element = part.evaluate().single;
  if (element == focused) return true;
  var found = false;
  element.visitAncestorElements((ancestor) {
    found = ancestor == focused;
    return !found;
  });
  if (found) return true;
  (focused as Element).visitAncestorElements((ancestor) {
    found = ancestor == element;
    return !found;
  });
  return found;
}

/// Where the headline and «حذف الصف» stand in a frame of a sheet, in dp:
/// from the sheet's top and from its foot above the keyboard, and from the
/// details they would scroll with.
typedef SheetPlaces = ({
  double headFromTop,
  double headFromDetails,
  double deleteFromFoot,
  double deleteFromDetails,
});

/// Where the headline and «حذف الصف» of [parts] stand in a frame: from
/// the [sheet]'s top, and from its foot above the [keyboard]; and from
/// what they scroll with, the first detail (the batch) and the last before
/// the actions ([anchor]: the count, or a net's code).
SheetPlaces placesIn(WidgetTester tester, Finder sheet, double keyboard,
    RowSheetParts parts, Finder anchor) {
  final view = tester.getRect(sheet);
  final head = tester.getRect(parts.headline);
  final action = tester.getRect(parts.delete);
  return (
    headFromTop: head.top - view.top,
    headFromDetails: tester.getRect(parts.batch).top - head.top,
    deleteFromFoot: view.bottom - keyboard - action.bottom,
    deleteFromDetails: action.top - tester.getRect(anchor).bottom,
  );
}

/// The frames of [frames] where the headline or the actions stood
/// otherwise than at [rest]: a part that stays at rest away from its edge
/// of the sheet, or one that scrolls away from the details; where nothing
/// overflows ([scrolls] null), each stays at its edge.
List<String> standingOtherwise(
    List<(int, SheetPlaces)> frames, SheetPlaces rest, Scrolling? scrolls) {
  final (:header, :actions) = scrolls ?? (header: false, actions: false);
  return [
    for (final (frame, at) in frames)
      if (!(header
              ? _near(at.headFromDetails, rest.headFromDetails)
              : _near(at.headFromTop, rest.headFromTop)) ||
          !(actions
              ? _near(at.deleteFromDetails, rest.deleteFromDetails)
              : _near(at.deleteFromFoot, rest.deleteFromFoot)))
        'frame $frame: $at',
  ];
}

bool _near(double a, double b) => (a - b).abs() < 0.01;
