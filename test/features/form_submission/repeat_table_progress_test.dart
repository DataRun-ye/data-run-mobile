import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_table_rows_source.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../dev/support/form_template_fixture.dart';

/// A Progress field in the form's repeat table: a status the app knows
/// shows its badge; one it does not (a newer form's) shows as its text.
void main() {
  late FieldInstance<dynamic> progressField;

  setUp(() {
    final repository = formRepositoryFromJson({
      'uid': 'progress-form-v1',
      'name': 'Progress form',
      'versionUid': 'progress-form-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'status-field',
          'name': 'status',
          'label': {'en': 'Status'},
          'type': 'Progress',
        },
      ],
      'sections': <Object?>[],
      'options': <Object?>[],
    });
    final form = FormGroup(
      FormElementControlBuilder.formDataControls(repository, const {}),
    );
    final root = Section(
      template: repository.rootSection,
      form: form,
      elements: FormElementBuilder.buildFormElements(
        form,
        repository,
        initialFormValue: const {},
      ),
    )..bindControlReferences();
    progressField = root.element('status') as FieldInstance<dynamic>;
  });

  Future<void> pumpValue(WidgetTester tester, String status) async {
    progressField.updateValue(status);
    final source = RepeatTableDataSource();
    addTearDown(source.dispose);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: Scaffold(body: Builder(
        builder: (_) => source.userFriendlyValue(progressField),
      )),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a status the app knows shows its badge and its name',
      (tester) async {
    await pumpValue(tester, 'DONE');

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('a status the app does not know shows as its text, never throws',
      (tester) async {
    await pumpValue(tester, 'PAUSED');

    expect(tester.takeException(), isNull);
    expect(find.text('PAUSED'), findsOneWidget);
  });
}
