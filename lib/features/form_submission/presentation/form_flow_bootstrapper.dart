import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/form_flow_bootstrapper_controller.dart';
import 'package:datarunmobile/features/form_submission/presentation/record_place.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

class FormFlowBootstrapper extends StatefulWidget {
  const FormFlowBootstrapper({
    Key? key,
    this.submissionId,
    this.formId,
    this.versionId,
    this.assignmentId,
    this.placePicked = false,
  }) : super(key: key);
  final String? formId;
  final String? versionId;
  final String? assignmentId;
  final String? submissionId;

  /// The person just picked [assignmentId] from a sheet that named its
  /// place: a new record is made there without asking again.
  final bool placePicked;

  @override
  State<FormFlowBootstrapper> createState() => _FormFlowBootstrapperState();
}

class _FormFlowBootstrapperState extends State<FormFlowBootstrapper> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    try {
      var assignmentId = widget.assignmentId;
      final formId = widget.formId;
      // A new record of a form with a list field, in a place with no list
      // from the server and none of its records on the phone, is made only
      // once the person says the place is right, or picks another; backing
      // out makes none.
      if (widget.submissionId == null &&
          formId != null &&
          assignmentId != null) {
        assignmentId = await confirmNewRecordPlace(
          context,
          database: appLocator<AppDatabase>(),
          formId: formId,
          assignmentId: assignmentId,
          placePicked: widget.placePicked,
        );
        if (!mounted) return;
        if (assignmentId == null) {
          await Navigator.of(context).maybePop();
          return;
        }
      }
      await FormFlowBootstrapperController(
        formId: formId,
        versionId: widget.versionId,
        assignmentId: assignmentId,
      ).bootstrapFlow(widget.submissionId);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // What is true while the place is asked about and the form is built:
    // the form is opening. No draft exists yet, and no session is checked
    // here. When it fails, the progress stops: what went wrong, what to
    // do, and «رجوع».
    final error = _error;
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: error == null
                  ? [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(s.openingForm, textAlign: TextAlign.center),
                    ]
                  : [
                      Icon(Icons.error_outline,
                          size: 40, color: theme.colorScheme.error),
                      const SizedBox(height: 16),
                      Text(s.openingFormFailed,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(ErrorMessage.getMessage(error),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const ValueKey('form-flow-back'),
                        onPressed: () => Navigator.of(context).maybePop(),
                        child: Text(s.goBack),
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
