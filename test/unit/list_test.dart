import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/accumulator_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/models/pairs_model.dart';

void main() {
  test('AccumulatorSum: empty map', () {
    final AccumulatorSum<int, int> acc = AccumulatorSum<int, int>();
    expect(acc.values, isEmpty);
  });

  test('AccumulatorSum: one element', () {
    final AccumulatorSum<int, int> acc = AccumulatorSum<int, int>();
    acc.cumulate(1, 2);
    expect(acc.values, <int, int>{1: 2});
  });

  test('AccumulatorSum: two elements', () {
    final AccumulatorSum<int, int> acc = AccumulatorSum<int, int>();
    acc.cumulate(1, 2);
    acc.cumulate(2, 3);
    expect(acc.values, <int, int>{1: 2, 2: 3});
  });

  test('AccumulatorSum: two elements with same key', () {
    final AccumulatorSum<int, int> acc = AccumulatorSum<int, int>();
    acc.cumulate(1, 2);
    acc.cumulate(1, 3);
    expect(acc.values, <int, int>{1: 5});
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

  group('compareAsciiLowerCase', () {
    test('ignores ASCII case', () {
      expect(compareAsciiLowerCase('apple', 'Banana'), -1);
      expect(compareAsciiLowerCase('Banana', 'apple'), 1);
    });

    test('breaks case-only ties with upper-case first', () {
      expect(compareAsciiLowerCase('Abc', 'abc'), -1);
      expect(compareAsciiLowerCase('abc', 'Abc'), 1);
      expect(compareAsciiLowerCase('abc', 'abc'), 0);
    });

    test('orders a prefix before the longer string', () {
      expect(compareAsciiLowerCase('ab', 'ABC'), -1);
      expect(compareAsciiLowerCase('ABC', 'ab'), 1);
    });

    test('does not fold non-ASCII letters', () {
      expect(compareAsciiLowerCase('É', 'é'), -1);
    });
  });
}
