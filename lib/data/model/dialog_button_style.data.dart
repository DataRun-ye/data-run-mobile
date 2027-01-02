import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
part 'dialog_button_style.data.freezed.dart';

/// A completion sheet's button: its words and its icon. The sheet paints
/// it from the theme (`QBottomSheetDialog`): the main one filled, the
/// secondary outlined.
@freezed
abstract class DialogButtonStyle with _$DialogButtonStyle {
  const factory DialogButtonStyle.mainButton({
    required String text,
    IconData? iconData,
  }) = MainButton;

  const factory DialogButtonStyle.secondaryButton({
    required String text,
    IconData? iconData,
  }) = SecondaryButton;

  // Custom concrete buttons
  factory DialogButtonStyle.finalizeButton() => MainButton(
        text: S.current.finalData,
        iconData: Icons.check,
      );
}
