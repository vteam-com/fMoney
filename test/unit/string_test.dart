import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/string_helper.dart';

void main() {
  group('splitAtDecimalSeparator', () {
    test('splits the formatted text, so rounding never drops the carried unit', () {
      // 1.999 formats as $2.00, the whole part must be $2 (not the truncated $1)
      expect(getAmountAsStringPartsUsingCurrency(1.999), ('\$2', '.00'));
      expect(getAmountAsStringPartsUsingCurrency(-1234.5), ('-\$1,234', '.50'));
      expect(splitAtDecimalSeparator(formatDoubleUpToFiveZero(1.999999, showPlusSign: true), '.'), ('+2', ''));
      expect(splitAtDecimalSeparator('+1.5', '.'), ('+1', '.5'));
    });

    test('leaves the whole part empty when it is zero', () {
      expect(getAmountAsStringPartsUsingCurrency(0.5), ('', '\$0.50'));
      expect(splitAtDecimalSeparator('+0.5', '.'), ('', '+0.5'));
    });
  });

  group('String Comparison:', () {
    test('Case-Insensitive String Comparison', () {
      expect(stringCompareIgnoreCasing('Hello', 'hello'), 0);

      expect(stringCompareIgnoreCasing('world', ''), 1);

      expect(stringCompareIgnoreCasing('', 'world'), -1);

      // Test case where strings are different
      expect(stringCompareIgnoreCasing('abc', 'abcD'), -1);

      expect(stringCompareIgnoreCasing('abcD', 'abc'), 1);
    });
  });

  test('String Comparison Perf:', () {
    int time1 = 0;
    int time2 = 0;

    // Standard .toUpperCase() comparison
    final Stopwatch stopwatch = Stopwatch()..start();
    for (int i = 0; i < 200000; i++) {
      // Simulating the "slow" implementation inline for baseline
      'world'.toUpperCase().compareTo('WORLD'.toUpperCase());
      'banana'.toUpperCase().compareTo(''.toUpperCase());
      ''.toUpperCase().compareTo('banana'.toUpperCase());
      'a very long string that is different right from the start'.toUpperCase().compareTo(
        'The very long string that is different right from the start'.toUpperCase(),
      );
    }
    stopwatch.stop();
    time1 = stopwatch.elapsedMilliseconds;

    // Current implementation (Optimized)
    final Stopwatch stopwatch2 = Stopwatch()..start();
    for (int i = 0; i < 200000; i++) {
      stringCompareIgnoreCasing('world', 'WORLD');
      stringCompareIgnoreCasing('banana', '');
      stringCompareIgnoreCasing('', 'banana');
      stringCompareIgnoreCasing(
        'a very long string that is different right from the start',
        'The very long string that is different right from the start',
      );
    }
    stopwatch2.stop();
    time2 = stopwatch2.elapsedMilliseconds;

    // We expect the optimized version to be faster or at least comparable
    expect(time2, lessThanOrEqualTo(time1 * 2));
  });

  group('String getStringBetweenTwoTokens:', () {
    test('getStringBetweenTwoTokens', () {
      expect(
        getStringDelimitedStartEndTokens(
          'hello Sun in the Sky tonight',
          'Sun',
          'Sky',
        ),
        'Sun in the Sky',
      );
    });
  });

  group('String shortening:', () {
    test('Smart Full name to initials', () {
      // make sure that above 5 letter still works
      expect(shortenLongText('Bob Smith'), 'B.S');

      expect(shortenLongText('Test'), 'Test');

      expect(shortenLongText('J F K'), 'J F K');

      expect(shortenLongText('Jean-Pierre Joseph Duplessis'), 'J.J.D');

      expect(shortenLongText('A Job'), 'A Job');
    });
  });

  group('extractAmount', () {
    test('Extract amount from string simple case', () {
      expect(attemptToGetDoubleFromText('123'), equals(123));
    });

    test('Extract negative amount from string simple case', () {
      expect(attemptToGetDoubleFromText('-123'), equals(-123));
    });

    test('Extract amount from string simple case', () {
      expect(attemptToGetDoubleFromText('123.45'), equals(123.45));
    });

    test('Extract amount from string simple case longer', () {
      expect(attemptToGetDoubleFromText('123456'), equals(123456));
    });

    test('Extract amount from string simple case longer with decimal', () {
      expect(attemptToGetDoubleFromText('123456.78'), equals(123456.78));
    });

    test('Extract amount from string with dollars', () {
      expect(
        attemptToGetDoubleFromText('Price: \$10,000.99'),
        equals(10000.99),
      );
    });

    test('Extract amount from string with pounds', () {
      expect(attemptToGetDoubleFromText('Total: £1,234.56'), equals(1234.56));
    });

    test('Extract amount from string with yen', () {
      expect(attemptToGetDoubleFromText('Amount: ¥9,876.54'), equals(9876.54));
    });

    test('Extract amount from string with no amount', () {
      expect(attemptToGetDoubleFromText('No amount in this string'), isNull);
    });

    test('Extract amount from string with invalid format', () {
      expect(
        attemptToGetDoubleFromText('Invalid amount: \$1,2,3,4,5,6.78'),
        123456.78,
      );
    });
  });

  test('Extract amount from currency text', () {
    expect(attemptToGetDoubleFromText('\$1,234.56'), equals(1234.56));
    expect(attemptToGetDoubleFromText('€1.234,56'), equals(1234.56));
    expect(attemptToGetDoubleFromText('¥10,000.75'), equals(10000.75));

    // Additional test cases
    expect(attemptToGetDoubleFromText('\$123'), equals(123.0)); // No decimals
    expect(
      attemptToGetDoubleFromText('\$0.99'),
      equals(0.99),
    ); // Less than 1 dollar
    expect(attemptToGetDoubleFromText('\$0'), equals(0.0)); // Zero amount
    expect(
      attemptToGetDoubleFromText('Invalid string'),
      isNull,
    ); // Invalid input
  });

  test('Extract amount from currency text long decimals', () {
    expect(formatDoubleUpToFiveZero(0.12345), equals('0.12345'));
    expect(formatDoubleUpToFiveZero(0.0000000123), equals('0'));
    expect(formatDoubleUpToFiveZero(0.0000123), equals('0.00001'));
  });

  group('parseAmountFlexible', () {
    test('parses plain and grouped numbers in both separator styles', () {
      expect(parseAmountFlexible('1234.56'), 1234.56);
      expect(parseAmountFlexible('1,234.56'), 1234.56);
      expect(parseAmountFlexible('1.234,56'), 1234.56);
      expect(parseAmountFlexible('1 234,56'), 1234.56);
      expect(parseAmountFlexible('12,50'), 12.5);
      expect(parseAmountFlexible('1,234'), 1234);
      expect(parseAmountFlexible('1.234.567'), 1234.567);
      expect(parseAmountFlexible('\$.99'), 0.99);
    });

    test('ignores currency symbols and codes', () {
      expect(parseAmountFlexible('\$1,234.56'), 1234.56);
      expect(parseAmountFlexible('1 234,56 €'), 1234.56);
      expect(parseAmountFlexible('USD 12.00'), 12.0);
    });

    test('detects negative amounts', () {
      expect(parseAmountFlexible('-12.00'), -12.0);
      expect(parseAmountFlexible('\$-12.00'), -12.0);
      expect(parseAmountFlexible('-\$12.00'), -12.0);
      expect(parseAmountFlexible('12.00-'), -12.0);
      expect(parseAmountFlexible('(12.00)'), -12.0);
      expect(parseAmountFlexible('\$(1,234.56)'), -1234.56);
      expect(parseAmountFlexible('123.45 DR'), -123.45);
      expect(parseAmountFlexible('123.45DR'), -123.45);
      expect(parseAmountFlexible('123.45 CR'), 123.45);
    });

    test('does not treat surrounding words as sign markers', () {
      expect(parseAmountFlexible('Amount (USD): 12'), 12.0);
      expect(parseAmountFlexible('ADDRESS 12'), 12.0);
    });

    test('returns null without a number', () {
      expect(parseAmountFlexible(''), isNull);
      expect(parseAmountFlexible('ABC'), isNull);
    });
  });

  group('concat', () {
    test('joins with the separator', () {
      expect(concat('', 'a'), 'a');
      expect(concat('a', ''), 'a');
      expect(concat('a', 'b'), 'a; b');
    });

    test('with doNotConcatIfPresent, skips only a value already present', () {
      String reference = concat('', 'Memo', ';', true);
      reference = concat(reference, 'Payee', ';', true);
      reference = concat(reference, 'Split', ';', true);
      reference = concat(reference, 'Payee', ';', true);
      expect(reference, 'Memo;Payee;Split');
      // A value that is only part of an existing one is still appended
      expect(concat('Payee Inc', 'Payee', ';', true), 'Payee Inc;Payee');
    });
  });

  group('number and token helpers', () {
    test('formatPercent shows whole percentages and "<1%" for small non-zero ratios', () {
      expect(formatPercent(0.256), '26%');
      expect(formatPercent(0), '0%');
      expect(formatPercent(0.004), '<1%');
      expect(formatPercent(-0.004), '<1%');
      expect(formatPercent(-0.5), '-50%');
    });

    test('digitsOnly keeps the digits', () {
      expect(digitsOnly('ACCT-12 34'), '1234');
      expect(digitsOnly('none'), isEmpty);
    });

    test('lastAccountDigits returns the last four digits, or null when there are fewer', () {
      expect(lastAccountDigits('**** 5678-90'), '7890');
      expect(lastAccountDigits('1234'), '1234');
      expect(lastAccountDigits('12-3'), isNull);
    });

    test('alphanumericOnly keeps ASCII letters, digits and the characters asked for', () {
      expect(alphanumericOnly('T-Bird é 42'), 'TBird42');
      expect(alphanumericOnly('**12-34 x', alsoKeep: '*'), '**1234x');
    });
  });
}
