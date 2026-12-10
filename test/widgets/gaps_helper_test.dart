import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

void main() {
  test('each gap is a square of the SizeForPadding step it is named after', () {
    final Map<Widget Function(), double> expected = <Widget Function(), double>{
      gapNano: SizeForPadding.nano,
      gapSmall: SizeForPadding.small,
      gapMedium: SizeForPadding.medium,
      gapNormal: SizeForPadding.normal,
      gapLarge: SizeForPadding.large,
      gapHuge: SizeForPadding.huge,
      gapMassive: SizeForPadding.massive,
      gapGiant: SizeForPadding.giant,
    };
    for (final MapEntry<Widget Function(), double> entry in expected.entries) {
      final SizedBox box = entry.key() as SizedBox;
      expect(box.width, entry.value);
      expect(box.height, entry.value);
    }
  });
}
