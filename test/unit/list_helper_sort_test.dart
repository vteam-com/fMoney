import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/list_helper.dart';

void main() {
  test('sortDirected keeps an ascending comparison and flips it for descending', () {
    expect(sortDirected(-1, true), -1);
    expect(sortDirected(-1, false), 1);
    expect(sortDirected(0, false), 0);
  });

  test('sortByDate puts missing dates first in ascending order and last in descending order', () {
    final DateTime early = DateTime(2024, 1, 1);
    final DateTime late = DateTime(2024, 6, 1);

    expect(sortByDate(null, null), 0);
    expect(sortByDate(early, late), lessThan(0));
    expect(sortByDate(early, late, false), greaterThan(0));
    expect(sortByDate(null, early), lessThan(0));
    expect(sortByDate(early, null), greaterThan(0));
    expect(sortByDate(null, early, false), greaterThan(0));
    expect(sortByDate(early, null, false), lessThan(0));
  });

  test('sortByString ignores casing and follows the direction', () {
    expect(sortByString('apple', 'Banana', true), lessThan(0));
    expect(sortByString('apple', 'Banana', false), greaterThan(0));
    expect(sortByString('Apple', 'apple', true), 0);
  });

  test('sortByValue follows the direction', () {
    expect(sortByValue(1, 2.5, true), lessThan(0));
    expect(sortByValue(1, 2.5, false), greaterThan(0));
  });

  test('amount columns sort amounts and numbers by their value', () {
    final AmountModel small = AmountModel(amount: 1);
    final AmountModel big = AmountModel(amount: 10);

    expect(FieldType.amount.compareDisplayValues(small, big, true), lessThan(0));
    expect(FieldType.amount.compareDisplayValues(small, big, false), greaterThan(0));
    expect(FieldType.amount.compareDisplayValues(big, 5, true), greaterThan(0));
  });
}
