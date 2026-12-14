import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/ranges_model.dart';

void main() {
  test('increment slides the range up, never past the limit', () {
    final NumRange range = NumRange(min: 2020, max: 2022);

    range.increment(2023);
    expect(<num>[range.min, range.max], <num>[2021, 2023]);

    range.increment(2023);
    expect(<num>[range.min, range.max], <num>[2021, 2023]);
  });

  test('decrement slides the range down, never past the limit', () {
    final NumRange range = NumRange(min: 2020, max: 2022);

    range.decrement(2019);
    expect(<num>[range.min, range.max], <num>[2019, 2021]);

    range.decrement(2019);
    expect(<num>[range.min, range.max], <num>[2019, 2021]);
  });

  test('update replaces both ends', () {
    final NumRange range = NumRange(min: 1, max: 2)..update(10, 20);

    expect(<num>[range.min, range.max], <num>[10, 20]);
    expect(range.span, 11);
  });

  test('toString is the integer description', () {
    final NumRange range = NumRange(min: 3, max: 7);

    expect(range.toString(), range.descriptionAsInt);
    expect(range.toString(), allOf(contains('3'), contains('7')));
  });
}
