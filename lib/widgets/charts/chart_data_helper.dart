import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';

/// Space a chart reserves left of its plot area for the amount labels.
const double chartLeftTitlesReservedSize = 80;

/// Space a chart reserves below its plot area for its labels.
const double chartBottomTitlesReservedSize = 50;

/// How far from a whole number of label intervals a value may be and still count as on the interval.
const double _intervalTolerance = 1e-6;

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

/// Returns the titles of a chart: amounts in [currency] on the left in [leftReservedSize], [getBottomTitle] below
/// in [bottomReservedSize] every [bottomInterval] (fl_chart's choice when null) unless [showBottomTitles] is false,
/// and nothing on the top or right.
FlTitlesData chartTitlesData({
  required GetTitleWidgetFunction getBottomTitle,
  String currency = Constants.defaultCurrency,
  double leftReservedSize = chartLeftTitlesReservedSize,
  double bottomReservedSize = chartBottomTitlesReservedSize,
  bool showBottomTitles = true,
  double? bottomInterval,
}) {
  return FlTitlesData(
    topTitles: const AxisTitles(), // hide
    rightTitles: const AxisTitles(), // hide
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: leftReservedSize,
        getTitlesWidget: (double value, TitleMeta meta) => getWidgetChartAmount(value, meta, iso4217code: currency),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: showBottomTitles,
        reservedSize: bottomReservedSize,
        getTitlesWidget: getBottomTitle,
        interval: bottomInterval,
      ),
    ),
  );
}

/// Shows [text] as a chart's bottom-axis label, in tiny type.
Widget chartBottomLabel(String text, {TextAlign? textAlign}) => Text(
  text,
  textAlign: textAlign,
  style: const TextStyle(fontSize: SizeForText.tiny),
);

/// Returns a bottom-title builder showing, under each bar index, its label of [labels] built by [buildLabel]
/// ([chartBottomLabel] by default), and nothing for an index off the list.
GetTitleWidgetFunction chartIndexedTitles(List<String> labels, {Widget Function(String label)? buildLabel}) {
  return (double value, TitleMeta _) {
    final int index = value.toInt();
    if (index < 0 || index >= labels.length) {
      return const SizedBox.shrink();
    }
    return buildLabel?.call(labels[index]) ?? chartBottomLabel(labels[index]);
  };
}

/// Builds a chart axis label showing [value] in [iso4217code], in whole units.
///
/// The axis ends get a label only when they fall on the label interval: an off-grid end, such as a maximum of
/// 5,422,560 next to the 5,400,000 gridline, would be drawn over its neighbor.
Widget getWidgetChartAmount(double value, TitleMeta meta, {String iso4217code = Constants.defaultCurrency}) {
  final bool isAxisEnd = value == meta.min || value == meta.max;
  if (isAxisEnd && !_isOnInterval(value, meta.appliedInterval)) {
    return const SizedBox.shrink();
  }
  final Widget widget = Text(
    getAmountAsStringUsingCurrency(value, iso4217code: iso4217code, decimalDigits: 0),
    textAlign: TextAlign.end,
    softWrap: false,
    style: const TextStyle(fontSize: SizeForText.tiny),
  );

  return SideTitleWidget(meta: meta, child: widget);
}

/// Whether [value] is a whole multiple of [interval], within floating-point noise.
bool _isOnInterval(double value, double interval) {
  if (interval <= 0) {
    return true;
  }
  final double steps = value / interval;
  return (steps - steps.roundToDouble()).abs() < _intervalTolerance;
}
