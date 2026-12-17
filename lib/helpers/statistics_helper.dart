import 'dart:math' as math;

const double _zero = 0.0;
const double _half = 0.5;

/// Returns the average of [values]; 0 when there are none.
double mean(Iterable<num> values) {
  if (values.isEmpty) {
    return _zero;
  }
  return values.fold(_zero, (double sum, num value) => sum + value) / values.length;
}

/// Returns the population standard deviation of [values] around their [mean]; 0 when there are none.
double standardDeviation(Iterable<num> values) {
  if (values.isEmpty) {
    return _zero;
  }
  final double average = mean(values);
  return math.sqrt(mean(values.map((num value) => (value - average) * (value - average))));
}

/// Returns the median of [values], the average of the two middle values when their count is even;
/// null when there are none.
double? median(Iterable<num> values) {
  if (values.isEmpty) {
    return null;
  }
  final List<num> sorted = values.toList()..sort();
  final int middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle].toDouble() : (sorted[middle - 1] + sorted[middle]) * _half;
}
