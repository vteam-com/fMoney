import 'package:material_ui/material_ui.dart';

/// One row of the trend chart tooltip: a color key, a label and a value.
class TrendTooltipEntry {
  /// Creates a row whose key square is painted in [color], the color of its bar.
  const TrendTooltipEntry({required this.color, required this.label, required this.value});

  /// Color of the bar this row describes.
  final Color color;

  /// Series name, for example "Income".
  final String label;

  /// Formatted amount.
  final String value;
}
