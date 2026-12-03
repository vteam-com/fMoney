import 'package:flutter_test/flutter_test.dart';
import 'package:money/shared/domain/monthly_recurrence_helper.dart';

/// Returns one date on [day] of every month from [startYear]/[startMonth] for [count] months.
List<DateTime> _monthly(int startYear, int startMonth, int count, {int day = 5}) {
  return List<DateTime>.generate(count, (int i) => DateTime(startYear, startMonth + i, day));
}

void main() {
  group('isMonthlyRecurrence', () {
    test('a bill paid every month of one year is monthly', () {
      expect(isMonthlyRecurrence(dates: _monthly(2025, 1, 12), monthsWithTransactions: 12), isTrue);
    });

    test('a bill paid every month of three years is monthly', () {
      expect(isMonthlyRecurrence(dates: _monthly(2023, 1, 36), monthsWithTransactions: 36), isTrue);
    });

    test('a single purchase is not monthly, even when one year is viewed', () {
      expect(isMonthlyRecurrence(dates: <DateTime>[DateTime(2025, 6, 1)], monthsWithTransactions: 12), isFalse);
    });

    test('several payments in the same month count as one month', () {
      final List<DateTime> dates = List<DateTime>.generate(12, (int i) => DateTime(2025, 3, i + 1));
      expect(countDistinctMonths(dates), 1);
      expect(isMonthlyRecurrence(dates: dates, monthsWithTransactions: 12), isFalse);
    });

    test('twelve payments scattered over three years are not monthly', () {
      final List<DateTime> dates = _monthly(2023, 1, 12).map((DateTime d) => DateTime(d.year, d.month * 3, 5)).toList();
      expect(isMonthlyRecurrence(dates: dates, monthsWithTransactions: 36), isFalse);
    });

    test('a few missed months still count as monthly', () {
      final List<DateTime> dates = _monthly(2025, 1, 12)..removeRange(3, 5);
      expect(isMonthlyRecurrence(dates: dates, monthsWithTransactions: 12), isTrue);
    });

    test('a partial year is judged on the months that have transactions', () {
      expect(isMonthlyRecurrence(dates: _monthly(2026, 1, 4), monthsWithTransactions: 4), isTrue);
    });

    test('too few months are never monthly', () {
      expect(isMonthlyRecurrence(dates: _monthly(2026, 1, 2), monthsWithTransactions: 2), isFalse);
    });
  });
}
