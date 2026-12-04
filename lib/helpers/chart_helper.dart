import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

const double _lineWidth = 1.0;
const int _gradientTopAlpha = 100;
const int _gradientBottomAlpha = 10;

/// Helper functions for creating line charts.
/// Features:
/// - Data point sorting
/// - Gradient area fills
/// - Configurable dot display
/// Creates and returns a LineChartBarData object for displaying a line chart.
/// The data points are sorted by x value (date) in ascending order.
/// The line and its gradient fill are drawn in [color].
LineChartBarData getLineChartBarData(
  List<FlSpot> dataPoints, {
  required Color color,
  bool showDots = false,
}) {
  dataPoints.sort((FlSpot a, FlSpot b) => a.x.compareTo(b.x));

  return LineChartBarData(
    spots: dataPoints,
    isCurved: false,
    color: color,
    barWidth: _lineWidth,
    belowBarData: BarAreaData(
      show: true,
      gradient: LinearGradient(
        colors: <Color>[
          color.withAlpha(_gradientTopAlpha), // top
          color.withAlpha(_gradientBottomAlpha), // bottom
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),

    dotData: FlDotData(show: showDots), // Hide dots at endpoints
  );
}

/// Returns the horizontal offset of [x] in a plot [width] wide whose axis spans [minX] to [maxX].
/// Values before [minX], and every value when the axis has no span, sit at the left edge (0).
double chartXPosition(double x, double minX, double maxX, double width) {
  if (x <= minX || maxX <= minX) {
    return 0;
  }
  return (x - minX) / (maxX - minX) * width;
}
