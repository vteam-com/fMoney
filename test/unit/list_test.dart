import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/accumulator_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/models/pairs_model.dart';

void main() {
  test('AccumulatorSum: empty map', () {
    final AccumulatorSum<int> acc = AccumulatorSum<int>();
    expect(acc.values, isEmpty);
    expect(acc.getValue(1), 0);
  });

  test('AccumulatorSum: one element', () {
    final AccumulatorSum<int> acc = AccumulatorSum<int>();
    acc.cumulate(1, 2);
    expect(acc.values, <int, double>{1: 2});
  });

  test('AccumulatorSum: two elements', () {
    final AccumulatorSum<int> acc = AccumulatorSum<int>();
    acc.cumulate(1, 2);
    acc.cumulate(2, 3);
    expect(acc.values, <int, double>{1: 2, 2: 3});
    expect(acc.getKeys(), <int>[1, 2]);
  });

  test('AccumulatorSum: two elements with same key', () {
    final AccumulatorSum<int> acc = AccumulatorSum<int>();
    acc.cumulate(1, 2);
    acc.cumulate(1, 3);
    expect(acc.getValue(1), 5);
    acc.clear();
    expect(acc.containsKey(1), isFalse);
  });

  test('AccumulatorList keeps the distinct values of each key', () {
    final AccumulatorList<String, int> acc = AccumulatorList<String, int>()
      ..cumulate('a', 1)
      ..cumulate('a', 1)
      ..cumulate('a', 2);
    expect(acc.getList('a'), <int>[1, 2]);
    expect(acc.getList('b'), isEmpty);
    expect(acc.getValue('b'), isNull);
  });

  test('AccumulatorDateRange and AccumulatorAverage widen their slot per key', () {
    final AccumulatorDateRange<String> dates = AccumulatorDateRange<String>()
      ..cumulate('a', DateTime(2024, 3))
      ..cumulate('a', DateTime(2024, 1));
    expect(dates.getValue('a')!.min, DateTime(2024, 1));
    expect(dates.getValue('a')!.max, DateTime(2024, 3));
    expect(dates.getKeys(), <String>['a']);

    final AccumulatorAverage<String> averages = AccumulatorAverage<String>()
      ..cumulate('a', 2)
      ..cumulate('a', 4);
    expect(averages.getValue('a')!.getAverage(), 3);
  });

  test('MapAccumulatorSum sums per second-level key of each first-level key', () {
    final MapAccumulatorSum<int, int> acc = MapAccumulatorSum<int, int>()
      ..cumulate(1, 10, 2)
      ..cumulate(1, 10, 3)
      ..cumulate(1, 11, 4);
    expect(acc.getLevel1(1)!.values, <int, double>{10: 5, 11: 4});
    expect(acc.getLevel1(2), isNull);
  });

  test('sumBy and countBy total the values of each key in first-seen order', () {
    final List<String> words = <String>['bb', 'a', 'cc', 'ddd'];
    expect(sumBy(words, (String w) => w.length, (String w) => w.length * 1.5), <int, double>{2: 6, 1: 1.5, 3: 4.5});
    expect(countBy(words, (String w) => w.length), <int, int>{2: 2, 1: 1, 3: 1});
  });

  test('MapAccumulatorSet: level 1 groups the sets of each first key', () {
    final MapAccumulatorSet<int, String, int> acc = MapAccumulatorSet<int, String, int>();
    acc.cumulate(1, 'a', 10);
    acc.cumulate(1, 'a', 11);
    acc.cumulate(1, 'b', 20);

    expect(acc.getLevel1(1)!.values, <String, Set<int>>{
      'a': <int>{10, 11},
      'b': <int>{20},
    });
    expect(acc.getLevel1(2), isNull);
    expect(acc.find(1, 'a'), <int>{10, 11});
  });

  group('calculateSpread', () {
    test('returns correct spread for valid input', () {
      const double start = 1.0;
      const double end = 5.0;
      const int numEntries = 5;
      final List<double> expected = <double>[1.0, 2.0, 3.0, 4.0, 5.0];
      expect(calculateSpread(start, end, numEntries), expected);
    });

    test('returns empty list for numEntries <= 1', () {
      expect(calculateSpread(1.0, 5.0, 1), <double>[]);
      expect(calculateSpread(1.0, 5.0, 0), <double>[]);
    });
  });

  group('convertMapToListOfPair', () {
    test('returns empty list for empty map', () {
      expect(
        convertMapToListOfPair<String, int>(<String, int>{}).isEmpty,
        true,
      );
    });

    test('converts map to list of pairs correctly', () {
      final Map<String, int> map = <String, int>{'a': 1, 'b': 2, 'c': 3};
      final List<Pair<String, int>> expected = <Pair<String, int>>[
        Pair<String, int>('a', 1),
        Pair<String, int>('b', 2),
        Pair<String, int>('c', 3),
      ];
      expect(convertMapToListOfPair<String, int>(map), expected);
    });
  });

  group('firstWhereOrNull', () {
    test('returns the first match', () {
      expect(<int>[1, 2, 3, 4].firstWhereOrNull((int n) => n.isEven), 2);
    });

    test('returns null when nothing matches or the iterable is empty', () {
      expect(<int>[1, 3].firstWhereOrNull((int n) => n.isEven), isNull);
      expect(<int>[].firstWhereOrNull((int n) => true), isNull);
    });
  });

  test('sorted returns a sorted copy and leaves the source unchanged', () {
    final List<int> source = <int>[3, 1, 2];
    expect(source.sorted((int a, int b) => a.compareTo(b)), <int>[1, 2, 3]);
    expect(source, <int>[3, 1, 2]);
  });

  test('groupBy keeps first-seen key order and element order', () {
    final Map<bool, List<int>> groups = groupBy(<int>[1, 2, 3, 4, 5], (int n) => n.isEven);
    expect(groups.keys, <bool>[false, true]);
    expect(groups[false], <int>[1, 3, 5]);
    expect(groups[true], <int>[2, 4]);
  });
}
