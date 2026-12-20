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

/// A scanned code in the form's repeat table. Every code here is invented.
void main() {
  late FieldInstance<dynamic> codeField;

  setUp(() {
    final repository = formRepositoryFromJson({
      'uid': 'scan-form-v1',
      'name': 'Scan form',
      'versionUid': 'scan-form-v1',
      'versionNumber': 1,
      'fields': [
        {
          'id': 'code-field',
          'name': 'code',
          'label': {'en': 'Code'},
          'type': 'ScannedCode',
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
    codeField = root.element('code') as FieldInstance<dynamic>;
  });

  Future<void> pumpValue(WidgetTester tester, String code) async {
    codeField.updateValue(code);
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
      home: Scaffold(body: source.userFriendlyValue(codeField)),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a code shorter than 10 characters shows whole', (tester) async {
    await pumpValue(tester, 'AB12');

    expect(find.text('AB12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a longer code shows its first 10 characters', (tester) async {
    await pumpValue(tester, '0123456789ABCDEF');

    expect(find.text('0123456789'), findsOneWidget);
  });
}
