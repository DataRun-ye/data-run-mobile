import 'package:datarunmobile/database/shared/submissions_filter.dart';
import 'package:datarunmobile/generated/l10n.dart';

/// A band of entry days, as every screen that filters records names it
/// (the summary, the records table and its chips); «أي يوم» for none.
String dayBandLabel(DateFilterBand? band) {
  final s = S.current;
  return switch (band) {
    null => s.anyDay,
    DateFilterBand.today => s.today,
    DateFilterBand.lastThreeDays => s.lastThreeDays,
    DateFilterBand.thisWeek => s.thisWeek,
    DateFilterBand.thisMonth => s.thisMonth,
    DateFilterBand.lastThreeMonths => s.lastThreeMonths,
    DateFilterBand.thisYear => s.thisYear,
  };
}
