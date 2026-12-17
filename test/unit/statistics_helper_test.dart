import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/statistics_helper.dart';

void main() {
  test('mean and standardDeviation are 0 without values', () {
    expect(mean(<double>[]), 0);
    expect(standardDeviation(<int>[]), 0);
  });

  test('mean and standardDeviation describe the population of values', () {
    expect(mean(<int>[2, 4, 4, 4, 5, 5, 7, 9]), 5);
    expect(standardDeviation(<int>[2, 4, 4, 4, 5, 5, 7, 9]), 2);
  });

  test('median is the middle value, or the average of the two middle values', () {
    expect(median(<double>[]), isNull);
    expect(median(<double>[3, 1, 2]), 2);
    expect(median(<int>[4, 1, 3, 2]), 2.5);
  });
}
