import 'package:datarunmobile/data/model/bottom_sheet_content_model.data.dart';
import 'package:datarunmobile/data/model/dialog_button_style.data.dart';
import 'package:equatable/equatable.dart';

/// data class
class FormCompletionDialog with EquatableMixin {
  const FormCompletionDialog({
    required this.bottomSheetContentModel,
    required this.mainButton,
    required this.secondaryButton,
    this.emptyRepeats = const [],
  });

  final DialogContentModel bottomSheetContentModel;
  final FormCompletionButton mainButton;
  final FormCompletionButton secondaryButton;

  /// The labels of the repeats that show and hold no row, named as a soft
  /// warning before the record is marked final. TEMPORARY: until a form can
  /// declare a repeat's minimum (a property of the form, on the server).
  final List<String> emptyRepeats;

  @override
  List<Object?> get props =>
      [bottomSheetContentModel, mainButton, secondaryButton, emptyRepeats];
}

/// data class
class FormCompletionButton with EquatableMixin {
  const FormCompletionButton({
    required this.buttonStyle,
    required this.action,
  });

  final FormBottomDialogActionType action;
  final DialogButtonStyle buttonStyle;

  @override
  List<Object?> get props => [buttonStyle, action];
}

enum FormBottomDialogActionType { NotNow, MarkAsFinal, CheckFields }
