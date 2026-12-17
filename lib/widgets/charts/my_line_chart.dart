import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/charts/chart_data_helper.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

const int _trendSampleSize = 2;

/// Returns the line color for [dataPoints] from [theme]: warning when the latest value is negative,
/// success when trending up, error when trending down, disabled when there are too few points.
Color _trendColor(List<FlSpot> dataPoints, MoneyThemeData theme) {
  final List<FlSpot> sorted = List<FlSpot>.of(dataPoints)..sort((FlSpot a, FlSpot b) => a.x.compareTo(b.x));
  if (sorted.last.y.isNegative) {
    return theme.warning;
  }
  if (sorted.length >= _trendSampleSize) {
    return sorted.last.y >= sorted.first.y ? theme.success : theme.error;
  }
  return theme.disabled;
}

/// A stateless widget for my line chart.
class MyLineChart extends StatelessWidget {
  const MyLineChart({
    super.key,
    required this.dataPoints,
    required this.showDots,
  });

  final List<FlSpot> dataPoints;
  final bool showDots;

  @override
  Widget build(BuildContext context) {
    if (dataPoints.isEmpty) {
      return CenterMessage.noData();
    }
    return LineChart(
      LineChartData(
        lineBarsData: <LineChartBarData>[
          getLineChartBarData(dataPoints, color: _trendColor(dataPoints, context.colorTheme), showDots: showDots),
        ],
        gridData: const FlGridData(show: false),
        titlesData: chartTitlesData(
          getBottomTitle: (double value, TitleMeta meta) {
            if (value == meta.min || value == meta.max) {
              return const SizedBox();
            }
            final DateTime date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
            return chartBottomLabel(formatDate(date), textAlign: TextAlign.center);
          },
        ),
        borderData: getBorders(0, 0),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (LineBarSpot _) => Chart.tooltipColor(context),
            fitInsideVertically: true,
            fitInsideHorizontally: true,
            getTooltipItems: (List<LineBarSpot> touchedSpots) => touchedSpots.map((LineBarSpot touchedSpot) {
              final DateTime date = DateTime.fromMillisecondsSinceEpoch(
                touchedSpot.x.toInt(),
              );
              return LineTooltipItem(
                '${dateToString(date)}${SharedStrings.lineFeed}${getAmountAsStringUsingCurrency(touchedSpot.y)}',
                Chart.tooltipTextStyle(context),
              );
            }).toList(),
          ),
          // touchCallback: (LineTouchResponse touchResponse) {},
          handleBuiltInTouches: true,
        ),
      ),
    );
  }
}

/// Places [child] over the plot area of a [MyLineChart] that uses the default margins.
Widget lineChartPlotArea(Widget child) => Padding(
  padding: const EdgeInsets.only(left: chartLeftTitlesReservedSize, bottom: chartBottomTitlesReservedSize),
  child: child,
);

/// Paints [painter] over the plot area of a [MyLineChart] that uses the default margins.
Widget lineChartOverlay(CustomPainter painter) => lineChartPlotArea(CustomPaint(size: Size.infinite, painter: painter));

/// Formats a DateTime as 'yyyy\nMMM'.
String formatDate(DateTime date) => DateFormat(SharedStrings.dateFormatYearLineMonth).format(date);
