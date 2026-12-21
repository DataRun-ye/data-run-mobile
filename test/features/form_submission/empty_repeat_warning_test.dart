import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/features/form_submission/application/configure_form_completion_dialog.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/bottom_sheet.widget.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/form_completion_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:datarunmobile/core/util/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';
import '../../support/app_theme.dart';
import '../../support/real_fonts.dart';

/// Before a record is marked final, the completion sheet names each repeat
/// that shows and holds no row («"…" فارغ»): a soft warning, never a block.
/// Temporary, until a form can declare a repeat's minimum. Every label and
/// value is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  /// A form of three repeats: members (always shown), visits (shown when
  /// the status is done) and phones, each with one field; a mandatory day
  /// when [dayMandatory].
  Section build(Map<String, Object?> value, {bool dayMandatory = false}) {
    Map<String, Object?> repeat(String name, String label,
            {List<Map<String, Object?>> rules = const []}) =>
        {
          'id': '$name-section',
          'name': name,
          'path': name,
          'label': {'en': label, 'ar': label},
          'repeatable': true,
          'rules': rules,
        };
    final repository = formRepositoryFromJson({
      'uid': 'empty-form-v1',
      'name': 'Round',
      'versionUid': 'empty-form-v1',
      'versionNumber': 1,
      'fields': [
        {'id': 'status-field', 'name': 'status', 'type': 'Text'},
        {
          'id': 'day-field',
          'name': 'day',
          'type': 'Text',
          'mandatory': dayMandatory,
        },
        {
          'id': 'age-field',
          'name': 'age',
          'type': 'Integer',
          'path': 'members.age',
          'parent': 'members-section'
        },
        {
          'id': 'when-field',
          'name': 'when',
          'type': 'Text',
          'path': 'visits.when',
          'parent': 'visits-section'
        },
        {
          'id': 'num-field',
          'name': 'number',
          'type': 'Text',
          'path': 'phones.number',
          'parent': 'phones-section'
        },
      ],
      'sections': [
        repeat('members', 'Members'),
        repeat('visits', 'Visits', rules: [
          {
            'field': 'visits',
            'expression': "#{status} == 'DONE'",
            'action': 'Show',
          },
        ]),
        repeat('phones', 'Phones'),
      ],
      'options': <Object?>[],
    });
    final group = FormGroup(
        FormElementControlBuilder.formDataControls(repository, value));
    return Section(
      template: repository.rootSection,
      form: group,
      elements: FormElementBuilder.buildFormElements(group, repository,
          initialFormValue: value),
    )
      ..bindControlReferences()
      ..resolveDependencies()
      ..evaluate(emitEvent: false);
  }

  final rows = {
    'phones': [
      {'_id': 'p1', 'number': '700000001'},
    ],
  };

  test(
      'marking final names each repeat that shows and holds no row; a '
      'hidden one and one with rows are not named', () {
    final root = build({'status': 'NOT_STARTED', ...rows});
    final dialog = const ConfigureFormCompletionDialog()(root);

    expect(dialog.mainButton.action, FormBottomDialogActionType.MarkAsFinal);
    expect(dialog.emptyRepeats, ['Members']);
    root.dispose();
  });

  test('with errors to check first, no empty repeat is named', () {
    final root = build({'status': 'NOT_STARTED', ...rows}, dayMandatory: true)
      ..elementControl.markAllAsTouched();
    final dialog = const ConfigureFormCompletionDialog()(root);

    expect(dialog.mainButton.action, FormBottomDialogActionType.CheckFields);
    expect(dialog.emptyRepeats, isEmpty);
    root.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets(
        'the sheet says it in a soft line, «"Members" فارغ», with the next '
        'step, on the tertiary container, 4.5:1 or more in the '
        '${brightness.name} theme, and «بيانات نهائية» still marks the record '
        'final', (tester) async {
      final root = build({'status': 'DONE', ...rows});
      final dialog = const ConfigureFormCompletionDialog()(root);
      expect(dialog.emptyRepeats, ['Members', 'Visits']);
      FormBottomDialogActionType? chosen;
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        theme: appTheme(brightness: brightness),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async => chosen =
                  await showModalBottomSheet<FormBottomDialogActionType>(
                context: context,
                isScrollControlled: true,
                builder: (_) =>
                    QBottomSheetDialog(completionDialogModel: dialog),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await S.load(const Locale('ar'));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // That it is empty, and the next step.
      const next = 'أضف صفًا، أو تابع إن كان فارغًا فعلًا.';
      expect(find.text('"Members" فارغ. $next'), findsOneWidget);
      expect(find.text('"Visits" فارغ. $next'), findsOneWidget);
      final line = find.text('"Members" فارغ. $next');
      final box = tester.widget<Container>(find.ancestor(
          of: line,
          matching: find.byKey(const ValueKey('empty-repeat-Members'))));
      expect(
          contrastRatio(
              tester.renderObject<RenderParagraph>(line).text.style!.color!,
              (box.decoration! as BoxDecoration).color!),
          greaterThanOrEqualTo(4.5));
      // A soft warning: the scheme's tertiary pair, not the error's.
      final cs = appTheme(brightness: brightness).colorScheme;
      expect((box.decoration! as BoxDecoration).color, cs.tertiaryContainer);
      expect(tester.renderObject<RenderParagraph>(line).text.style!.color,
          cs.onTertiaryContainer);
      await tester.tap(find.text(S.current.finalData).last);
      await tester.pumpAndSettle();
      expect(chosen, FormBottomDialogActionType.MarkAsFinal);
      root.dispose();
    });
  }

  testWidgets(
      'at 360x640 dp and text 2.0, five repeats empty: nothing overflows; '
      'every line, the message and both buttons are reached by scrolling '
      'the sheet', (tester) async {
    await tester.runAsync(loadRealFonts);
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(360, 640) * 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final root = build({'status': 'DONE', ...rows});
    final asked = const ConfigureFormCompletionDialog()(root);
    final dialog = FormCompletionDialog(
      bottomSheetContentModel: asked.bottomSheetContentModel,
      mainButton: asked.mainButton,
      secondaryButton: asked.secondaryButton,
      emptyRepeats: const ['Members', 'Visits', 'Rooms', 'Nets', 'Guests'],
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: withRealFonts(appTheme()),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showModalBottomSheet<FormBottomDialogActionType>(
              context: context,
              isScrollControlled: true,
              builder: (_) => QBottomSheetDialog(completionDialogModel: dialog),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ));
    await S.load(const Locale('ar'));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final sheet = find.descendant(
        of: find.byType(QBottomSheetDialog),
        matching: find.byType(Scrollable));
    for (final label in dialog.emptyRepeats) {
      final line = find.byKey(ValueKey('empty-repeat-$label'));
      await tester.scrollUntilVisible(line, 80, scrollable: sheet.first);
      final at = tester.getRect(line);
      expect(at.top, greaterThanOrEqualTo(0), reason: label);
      expect(at.bottom, lessThanOrEqualTo(640), reason: label);
    }
    for (final button in [S.current.finalData, S.current.notNow]) {
      final at = tester.getRect(find.text(button).last);
      expect(at.top, greaterThanOrEqualTo(0), reason: button);
      expect(at.bottom, lessThanOrEqualTo(640), reason: button);
    }
    expect(tester.takeException(), isNull);
    root.dispose();
  });
}
