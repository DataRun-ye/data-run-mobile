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
    // here.
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  S.of(context).openingForm,
                  textAlign: TextAlign.center,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(ErrorMessage.getMessage(_error),
                      textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
