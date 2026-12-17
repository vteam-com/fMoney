// ignore: fcheck_one_class_per_file
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';

const double _zero = 0.0;

/// Collects values of type [V] by key [K] into one slot of type [S] per key.
///
/// Each subclass only says how a value joins its slot; this class keeps the map and its lookups.
class KeyedAccumulator<K, S, V> {
  /// Creates an accumulator whose [_combine] returns the slot of a key after adding a value to it,
  /// given the current slot (null for a new key).
  KeyedAccumulator(this._combine);

  /// Returns the slot holding a value added to the current slot (null when the key is new).
  final S Function(S? slot, V value) _combine;

  /// The slot of every key cumulated so far.
  final Map<K, S> values = <K, S>{};

  /// Clears all accumulated values.
  void clear() => values.clear();

  /// Returns true if the accumulator contains the specified key.
  bool containsKey(K key) => values.containsKey(key);

  /// Adds [value] to the slot of [key], creating the slot on first use.
  void cumulate(K key, V value) => values[key] = _combine(values[key], value);

  /// Returns a list of all the keys present in the accumulator.
  List<K> getKeys() => values.keys.toList();

  /// Returns the slot of [key], or null if not found.
  S? getValue(K key) => values[key];
}

/// Collects the distinct values of each key.
class AccumulatorList<K, V> extends KeyedAccumulator<K, Set<V>, V> {
  /// Creates an empty accumulator of value sets.
  AccumulatorList() : super((Set<V>? slot, V value) => (slot ?? <V>{})..add(value));

  /// Returns the values of [key] as a list; empty when the key is missing.
  List<V> getList(K key) => values[key]?.toList() ?? <V>[];
}

/// Sums the amounts of each key.
class AccumulatorSum<K> extends KeyedAccumulator<K, double, double> {
  /// Creates an empty accumulator of sums.
  AccumulatorSum() : super((double? slot, double value) => (slot ?? _zero) + value);

  /// Returns the sum of [key], or 0 if not found.
  @override
  double getValue(K key) => values[key] ?? _zero;
}

/// Tracks the date range of each key.
class AccumulatorDateRange<K> extends KeyedAccumulator<K, DateRange, DateTime> {
  /// Creates an empty accumulator of date ranges.
  AccumulatorDateRange() : super((DateRange? slot, DateTime value) => (slot ?? DateRange())..inflate(value));
}

/// Calculates running averages for values by key.
class AccumulatorAverage<K> extends KeyedAccumulator<K, RunningAverage, num> {
  /// Creates an empty accumulator of running averages.
  AccumulatorAverage() : super((RunningAverage? slot, num value) => (slot ?? RunningAverage())..addValue(value));
}

/// Two-level accumulator: one [A] accumulator of second-level keys [I] and values [V] per first-level key [K].
class MapAccumulator<K, I, V, A extends KeyedAccumulator<I, Object?, V>> {
  /// Creates an empty two-level accumulator whose second level is built by [_create].
  MapAccumulator(this._create);

  /// Builds the second-level accumulator of a new first-level key.
  final A Function() _create;

  /// The second-level accumulator of every first-level key.
  final Map<K, A> map = <K, A>{};

  /// Accumulates [v] under the first-level key [k] and the second-level key [i].
  void cumulate(K k, I i, V v) => map.putIfAbsent(k, _create).cumulate(i, v);

  /// Returns the second-level accumulator of [key], or null if not found.
  A? getLevel1(K key) => map[key];
}

/// Two-level accumulator mapping keys to sums.
class MapAccumulatorSum<K, I> extends MapAccumulator<K, I, double, AccumulatorSum<I>> {
  /// Creates an empty two-level accumulator of sums.
  MapAccumulatorSum() : super(AccumulatorSum<I>.new);
}

/// Two-level accumulator mapping keys to sets.
class MapAccumulatorSet<K, I, V> extends MapAccumulator<K, I, V, AccumulatorList<I, V>> {
  /// Creates an empty two-level accumulator of value sets.
  MapAccumulatorSet() : super(AccumulatorList<I, V>.new);

  /// Retrieves the set of values [V] associated with the given keys [K] and [I].
  /// If no values are found for the given keys, an empty set is returned.
  Set<V> find(K key1, I key2) => map[key1]?.getValue(key2) ?? <V>{};
}

/// Tracks running statistics for numeric values.
/// Features:
/// - Count tracking
/// - Sum calculation
/// - Zero handling
/// - Min/max range
class RunningAverage {
  NumRange range = NumRange(min: double.infinity, max: -double.infinity);

  int _count = 0;
  int _countZeros = 0;
  num _sum = 0.0;

  /// Adds a new value to the running average calculation.
  void addValue(num newValue) {
    if (isConsideredZero(newValue)) {
      _countZeros++;
    } else {
      _sum += newValue;
      _count++;
      range.inflate(newValue);
    }
  }

  /// Returns formatted description with average as integer and count.
  String get descriptionAsInt =>
      '${SharedStrings.runningAverageLabel}${SharedStrings.lineFeed}'
      '${range.descriptionAsInt}${SharedStrings.lineFeed}$descriptionCount';

  /// Returns formatted description with average as money and count.
  String get descriptionAsMoney =>
      '${SharedStrings.runningAverageLabel}${SharedStrings.lineFeed}'
      '${range.descriptionAsMoney}${SharedStrings.lineFeed}$descriptionCount';

  /// Returns formatted count description including zero values.
  String get descriptionCount {
    if (_countZeros == 0) {
      return '$_count${SharedStrings.runningAverageEntriesSuffix}';
    }
    return '$_count'
        '${SharedStrings.runningAverageOfInfix}'
        '${_count + _countZeros}'
        '${SharedStrings.runningAverageNonZeroEntriesSuffix}';
  }

  /// Returns the average of the non-zero values.
  double getAverage() {
    if (_count == 0) {
      return 0.0; // Handle case where no values have been added yet
    }
    return _sum / _count;
  }
}
