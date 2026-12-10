import 'package:flutter_test/flutter_test.dart';
import 'package:money/widgets/pure/currency_label_widget.dart';

void main() {
  test('CurrencyLabel describes itself as its currency and flag', () {
    expect(const CurrencyLabel(threeLetterCurrencySymbol: 'CAD', flagId: 'ca').toString(), 'CAD:ca');
  });
}
