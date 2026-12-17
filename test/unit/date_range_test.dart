import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/ranges_model.dart';

void main() {
  test('durationInMonths is never 0, so per-month averages never divide by zero', () {
    expect(DateRange().durationInMonths, 1);
    expect(DateRange(min: DateTime(2024, 1, 1), max: DateTime(2024, 1, 10)).durationInMonths, 1);
    expect(DateRange(min: DateTime(2024, 1, 1), max: DateTime(2024, 12, 31)).durationInMonths, 12);
  });

  test('durationInMonths counts the calendar months touched, both ends included', () {
    expect(DateRange(min: DateTime(2024, 1, 1), max: DateTime(2024, 3, 31)).durationInMonths, 3);
    expect(DateRange(min: DateTime(2024, 12, 31), max: DateTime(2025, 1, 1)).durationInMonths, 2);
  });

  test('a range with both ends equals any range it contains', () {
    final DateRange year = DateRange(min: DateTime(2024, 1, 1), max: DateTime(2024, 12, 31));

    expect(year == DateRange(min: DateTime(2024, 3, 1), max: DateTime(2024, 6, 30)), isTrue);
    expect(year == DateRange(min: DateTime(2023, 12, 1), max: DateTime(2024, 6, 30)), isFalse);
    expect(year == DateRange(min: DateTime(2024, 3, 1), max: DateTime(2025, 1, 1)), isFalse);
    expect(year == DateRange(min: DateTime(2024, 3, 1)), isFalse);
  });

  test('hashCode combines both ends, or uses the start alone', () {
    final DateTime start = DateTime(2024, 1, 1);
    final DateTime end = DateTime(2024, 12, 31);

    expect(DateRange(min: start, max: end).hashCode, start.hashCode ^ end.hashCode);
    expect(DateRange(min: start).hashCode, start.hashCode);
  });

  test('toString shows both ends, with a placeholder for a missing one', () {
    expect(DateRange(min: DateTime(2024, 1, 2), max: DateTime(2024, 3, 4)).toString(), '2024-01-02 : 2024-03-04');
    expect(DateRange(min: DateTime(2024, 1, 2)).toString(), '2024-01-02 : ____-__-__');
  });

  test('inflate widens the range to include a date and ignores a missing one', () {
    final DateRange range = DateRange()..inflate(null);
    expect(range.min, isNull);

    range
      ..inflate(DateTime(2024, 3, 1))
      ..inflate(DateTime(2024, 1, 1))
      ..inflate(DateTime(2024, 6, 1))
      ..inflate(DateTime(2024, 2, 1))
      ..inflate(null);

    expect(range.min, DateTime(2024, 1, 1));
    expect(range.max, DateTime(2024, 6, 1));
  });
}
