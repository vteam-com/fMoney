import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/chart_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Default space a [MyLineChart] reserves left of its plot area for the amount labels.
const double lineChartMarginLeft = 80;

/// Default space a [MyLineChart] reserves below its plot area for the date labels.
const double lineChartMarginBottom = 50;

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
    this.marginLeft = lineChartMarginLeft,
    this.marginBottom = lineChartMarginBottom,
  });

  final List<FlSpot> dataPoints;
  final double marginBottom;
  final double marginLeft;
  final bool showDots;

  @override
  Widget build(BuildContext context) {
    if (dataPoints.isEmpty) {
      return CenterMessage(message: AppL10n.tr(AppTranslationKeys.noDataToDisplay));
    }
    return LineChart(
      LineChartData(
        lineBarsData: <LineChartBarData>[
          getLineChartBarData(dataPoints, color: _trendColor(dataPoints, context.colorTheme), showDots: showDots),
        ],
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(), // hide
          rightTitles: const AxisTitles(), // hide
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: marginLeft,
              getTitlesWidget: getWidgetChartAmount,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: marginBottom,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox();
                }
                final DateTime date = DateTime.fromMillisecondsSinceEpoch(
                  value.toInt(),
                );
                return Text(
                  formatDate(date),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: SizeForText.tiny),
                ); // Format as HH:MM
              },
            ),
          ),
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
  padding: const EdgeInsets.only(left: lineChartMarginLeft, bottom: lineChartMarginBottom),
  child: child,
);

/// Paints [painter] over the plot area of a [MyLineChart] that uses the default margins.
Widget lineChartOverlay(CustomPainter painter) => lineChartPlotArea(CustomPaint(size: Size.infinite, painter: painter));

/// Formats a DateTime as 'yyyy\nMMM'.
String formatDate(DateTime date) => DateFormat(SharedStrings.dateFormatYearLineMonth).format(date);
