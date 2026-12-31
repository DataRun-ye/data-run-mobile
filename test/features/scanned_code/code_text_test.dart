import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/itn_labels.dart';

/// How a stored code reads (scan-flow design 1.6 and 1.7). Every code here
/// is invented.
void main() {
  setUpAll(() => S.load(const Locale('ar')));

  const settings = ScanSettings(levelLabels: {
    'LOGISTIC_UNIT': {'ar': 'بندل'},
    'TRADE_ITEM': {'ar': 'ناموسية'},
  });
  final texts = CodeTexts(ScanWords(settings, 'ar'));
  String ltr(String text) => '\u2066$text\u2069';

  test('a bale reads its number\'s last 4 digits, a net its serial\'s last 5',
      () {
    expect(texts.headline(baleCode), 'بندل ${ltr('…\u20608274')}');
    expect(texts.headline(netCode), 'ناموسية ${ltr('…\u206061AD7')}');
    expect(texts.headline('(00)069733253918768274'), 'بندل ${ltr('…\u20608274')}',
        reason: 'typed, (00) alone');
  });

  testWidgets(
      'a tail never breaks after its «…»: short of room, it moves to the '
      'next line whole (design 2.4)', (tester) async {
    const style = TextStyle(fontSize: 20);
    TextPainter painter(String text, [double? width]) => TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
        )..layout(maxWidth: width ?? double.infinity);
    final headline = texts.headline(netCode);
    final ellipsis = headline.indexOf('…');
    final whole = painter(headline).width;
    final upToEllipsis = painter(headline.substring(0, ellipsis + 1)).width;
    expect(upToEllipsis, lessThan(whole - 40));

    final wrapped = painter(headline, (upToEllipsis + whole) / 2);
    final tail = wrapped.getBoxesForSelection(TextSelection(
        baseOffset: ellipsis, extentOffset: headline.indexOf('7') + 1));
    expect(wrapped.computeLineMetrics(), hasLength(2));
    expect({for (final box in tail) box.top}, hasLength(1),
        reason: '«…61AD7» on one line');
  });

  test('a serial no longer than its tail shows whole, without «…»', () {
    expect(texts.headline('(01)06973325391877(21)A1'), 'ناموسية ${ltr('A1')}');
  });

  test('a form without level words reads the app\'s', () {
    final plain = CodeTexts(ScanWords(ScanSettings.none, 'ar'));
    expect(plain.headline(baleCode), 'وحدة شحن ${ltr('…\u20608274')}');
  });

  test(
      'a raw scan\'s separators show as a mark, so the stored value reads '
      'as it is', () {
    // The net's DataMatrix as an app up to 6.1.x stored it: GS before
    // (01) and after (10), which a Text draws as nothing.
    expect(texts.headline(netSymbol),
        ltr('\u241D010697332539187711251200' '10YE522545\u241D' '21032561AD7'));
    expect(texts.headline('A\u0000B\u007FC'), ltr('A\u2400B\u2421C'),
        reason: 'every control character, DEL too');
    expect(texts.spoken(netSymbol), netSymbol,
        reason: 'a screen reader skips them as stored');
  });

  test('a value that does not read as a code shows as stored, whole', () {
    const raw = ']C100069733253918768274';
    expect(texts.headline(raw), ltr(raw));
    expect(texts.details(raw), isNull);
    expect(texts.spoken(raw), raw);
  });

  test(
      'two rows sharing a tail both show more until they differ; the others '
      'keep theirs', () {
    const a = '(00)069733253918148274';
    const b = '(00)069733253918218274';
    const c = '(00)069733253918768281';
    const d = '(00)069733253918388274';
    final headlines = texts.headlines([a, b, null, c, a, d]);
    expect(headlines[a], 'بندل ${ltr('…\u206048274')}');
    expect(headlines[b], 'بندل ${ltr('…\u206018274')}');
    expect(headlines[d], 'بندل ${ltr('…\u206088274')}');
    expect(headlines[c], 'بندل ${ltr('…\u20608281')}');
    expect(headlines, hasLength(4));
  });

  test('a bale and a net never lengthen each other', () {
    const net = '(01)06973325391877(21)AB18274';
    final headlines = texts.headlines(['(00)069733253918768274', net]);
    expect(headlines['(00)069733253918768274'], 'بندل ${ltr('…\u20608274')}');
    expect(headlines[net], 'ناموسية ${ltr('…\u206018274')}');
  });

  test('the second line: the label\'s count, batch and month; «مكتوب» first',
      () {
    expect(texts.details(baleCode),
        'العدد: ${ltr('50')} · تشغيلة ${ltr('YE522545')} · إنتاج ${ltr('12/2025')}');
    expect(texts.details(netCode),
        'تشغيلة ${ltr('YE522545')} · إنتاج ${ltr('12/2025')}');
    expect(texts.details(baleCode, withCount: false),
        'تشغيلة ${ltr('YE522545')} · إنتاج ${ltr('12/2025')}');
    expect(texts.details('(00)069733253918768274', method: EntryMethod.typed),
        'مكتوب');
    expect(texts.details('(00)069733253918768274'), isNull);
  });

  test('spoken: «بندل ينتهي بـ 8274»', () {
    expect(texts.spoken(baleCode), 'بندل ينتهي بـ 8274');
    expect(texts.methodWord(EntryMethod.scanned), 'ممسوح');
    expect(texts.methodWord(EntryMethod.typed), 'مكتوب');
  });

  test('a label date: day 00 is its month; a full date reads whole', () {
    expect(labelDate('251200'), '12/2025');
    expect(labelDate('251215'), '15/12/2025');
    expect(labelDate('2512'), isNull);
  });
}
