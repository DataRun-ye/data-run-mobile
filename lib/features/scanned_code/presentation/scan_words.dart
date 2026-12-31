import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:scanned_code/scanned_code.dart';

/// A strip's words: what happened, then what to do (scan-flow design 1.2).
typedef StripWords = ({String title, String body});

/// The words a scanned-code field's screens say, with the level words its
/// form gives (design 0 and 1.2-1.3). A level the form gives no word for in
/// the phone's language reads as the app's word for it.
class ScanWords {
  ScanWords(this.settings, this.languageCode, [this._strings]);

  final ScanSettings settings;
  final String languageCode;
  final S? _strings;

  S get _s => _strings ?? S.current;

  /// The app's words these are read from.
  S get strings => _s;

  /// The word for [level]: the form's, else the app's.
  String level(CodeLevel level) =>
      settings.levelLabel(level, languageCode) ??
      switch (level) {
        CodeLevel.logisticUnit => _s.scanLogisticUnit,
        CodeLevel.tradeItem => _s.scanTradeItem,
      };

  String get bale => level(CodeLevel.logisticUnit);

  String get net => level(CodeLevel.tradeItem);

  /// Whether R4b's way out types the bale's count: only when the field fills
  /// a count field; else it types the code, from the bale number read.
  bool get typesCount => settings.fills.count != null;

  /// H0-H3.
  String hint(ScanHint hint) => switch (hint) {
        ScanHint.aim => _s.scanHintAim,
        ScanHint.bothBarcodes => _s.scanHintBothBarcodes,
        ScanHint.moreThanOneLabel => _s.scanHintMoreThanOneLabel,
        ScanHint.notReading => _s.scanHintNotReading,
      };

  /// R1-R6. R2 names the one level a field accepts, when it accepts one
  /// (R2a).
  StripWords refusal(LabelRefused refused) => switch (refused.refusal) {
        Refusal.otherProduct => (
            title: _s.scanOtherProductTitle,
            body: _s.scanOtherProductBody,
          ),
        Refusal.notALabel => _notALabel(),
        Refusal.unreadable => (
            title: _s.scanUnreadableTitle,
            body: _s.scanUnreadableBody,
          ),
        Refusal.baleNumberMissing => (
            title: _s.scanNumberMissingTitle(bale),
            body: _s.scanNumberMissingBody,
          ),
        Refusal.countMissing => (
            title: _s.scanCountMissingTitle(bale),
            body:
                typesCount ? _s.scanCountMissingBody : _s.scanNumberMissingBody,
          ),
        Refusal.duplicate => (
            title: _s.scanDuplicateTitle,
            body: _s.scanDuplicateBody('${refused.row ?? ''}'),
          ),
      };

  StripWords _notALabel() {
    final levels = settings.acceptedLevels;
    if (levels.length == 1) {
      final only = level(levels.single);
      return (title: _s.scanNotLevelTitle(only), body: _s.scanNotLevelBody(only));
    }
    return (
      title: _s.scanNotALabelTitle(bale, net),
      body: _s.scanNotALabelBody(bale, net),
    );
  }
}
