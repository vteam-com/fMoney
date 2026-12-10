import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

const double _leftTitlesReservedSize = 80;
const double _bottomTitlesReservedSize = 50;

/// Below this height the bottom labels are hidden: they would leave the bars no room and overflow the chart.
const double _minHeightForBottomTitles = _bottomTitlesReservedSize * 2;
const double _bottomTitlesInterval = 1;
const double _barWidthMargin = 80;
const double _barWidthMargins = _barWidthMargin * 2;
const double _barWidthDivisor = 2;
const double _maxBarWidth = 30;
const double _minBarWidth = 5;
const double _gridLineWidth = 1;

/// How far from a whole number of label intervals a value may be and still count as on the interval.
const double _intervalTolerance = 1e-6;
const double _legendMaxWidth = 60;
const double _horizontalLineAlpha = 0.3;

/// A stateless widget for chart.
class Chart extends StatelessWidget {
  const Chart({
    super.key,
    required this.list,
    this.currency = Constants.defaultCurrency,
  });
  final String currency;
  final List<PairXYY> list;
  @override
  Widget build(BuildContext context) {
    if (list.isEmpty) {
      return CenterMessage.noData();
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final List<BarChartGroupData> barChartData = <BarChartGroupData>[];

        double maxY = 0.0;
        double minY = 0.0;

        // 1. Calculate available width:
        double barWidth = getBarWidth(constraints, list.length);
        barWidth /= _barWidthDivisor;

        for (int index = 0; index < list.length; index++) {
          final PairXYY entry = list[index];
          maxY = max(maxY, entry.yValue1.toDouble());
          minY = min(minY, entry.yValue1.toDouble());
          if (entry.yValue2 != null) {
            maxY = max(maxY, entry.yValue2!.toDouble());
            minY = min(minY, entry.yValue2!.toDouble());
          }
          final BarChartGroupData bar = BarChartGroupData(
            x: index,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: entry.yValue1.toDouble(),
                borderRadius: BorderRadius.circular(SizeForRadius.small),
                color: context.colorTheme.colorBasedOnValue(entry.yValue1),
                width: barWidth, // Dynamically set the bar width
              ),
              if (entry.yValue2 != null)
                BarChartRodData(
                  toY: entry.yValue2!.toDouble(),
                  borderRadius: BorderRadius.circular(SizeForRadius.small),
                  color: context.colorTheme.info,
                  width: barWidth, // Dynamically set the bar width
                ),
            ],
          );

          barChartData.add(bar);
        }

        maxY = roundToTheNextNaturalFit(maxY.toInt()).toDouble();
        minY = minY == 0 ? 0 : -roundToTheNextNaturalFit(minY.toInt().abs()).toDouble();

        // A new key when the bar count changes stops fl_chart animating between lists of different
        // lengths, where hovering reads past the end of the new list.
        return BarChart(
          key: ValueKey<int>(barChartData.length),
          BarChartData(
            barGroups: barChartData,
            maxY: maxY,
            minY: minY,
            backgroundColor: Colors.transparent,
            borderData: getBorders(minY, maxY),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(), // hide
              rightTitles: const AxisTitles(), // hide
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: _leftTitlesReservedSize,
                  getTitlesWidget: (double value, TitleMeta meta) =>
                      getWidgetChartAmount(value, meta, iso4217code: currency),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: constraints.maxHeight >= _minHeightForBottomTitles,
                  reservedSize: _bottomTitlesReservedSize,
                  getTitlesWidget: _buildLegendBottom,
                  interval: _bottomTitlesInterval,
                ),
              ),
            ),
            gridData: getChartGridData(),
            barTouchData: getBarTouchedData(context, getTooltipText),
          ),
        );
      },
    );
  }

  /// Returns BarTouchData with tooltip rendering for bar charts.
  static BarTouchData getBarTouchedData(
    BuildContext context,
    String Function(BarChartGroupData, BarChartRodData) renderTooltip,
  ) => BarTouchData(
    enabled: true,
    touchTooltipData: BarTouchTooltipData(
      fitInsideHorizontally: true,
      fitInsideVertically: true,
      getTooltipColor: (BarChartGroupData _) => tooltipColor(context),

      getTooltipItem:
          (
            BarChartGroupData group,
            int groupIndex,
            BarChartRodData rod,
            int rodIndex,
          ) {
            keepUnused(groupIndex, rodIndex);
            return BarTooltipItem(
              renderTooltip(group, rod),
              tooltipTextStyle(context),
              textAlign: TextAlign.start,
            );
          },
    ),
    touchCallback:
        (
          FlTouchEvent event,
          BarTouchResponse? barTouchResponse,
        ) {
          if (event is FlLongPressStart) {
            if (barTouchResponse != null) {
              if (barTouchResponse.spot != null) {
                HapticFeedback.lightImpact();
                copyToClipboardAndInformUser(
                  context,
                  renderTooltip(
                    barTouchResponse.spot!.touchedBarGroup,
                    barTouchResponse.spot!.touchedRodData,
                  ),
                );
              }
            }
          }
        },
  );

  /// Calculates the bar width based on constraints and number of bars.
  static double getBarWidth(
    BoxConstraints constraints,
    int numberOfBars,
  ) {
    // 1. Calculate available width:
    const double margins = _barWidthMargins;
    final double availableWidth = constraints.maxWidth - margins;

    // 2. Calculate bar width (adjust as needed):
    double barWidth = availableWidth / numberOfBars;

    if (barWidth > _maxBarWidth) {
      // Set max bar width to 30
      barWidth = _maxBarWidth;
    }

    if (barWidth < _minBarWidth) {
      // Set min bar width to 5
      barWidth = _minBarWidth;
    }
    return barWidth;
  }

  /// Returns FlGridData with optional horizontal grid lines.
  static FlGridData getChartGridData() => FlGridData(
    drawVerticalLine: false,
    getDrawingHorizontalLine: (double value) => FlLine(
      color: getHorizontalLineColorBasedOnValue(value),
      strokeWidth: _gridLineWidth, // Set the thickness of the grid lines
    ),
  );

  /// Formats tooltip text for a bar chart group and rod.
  String getTooltipText(BarChartGroupData group, BarChartRodData rod) =>
      '${list[group.x].xText}${SharedStrings.lineFeed}${getAmountAsStringUsingCurrency(rod.toY, iso4217code: currency)}';

  /// Background of every chart tooltip, so they all look alike.
  static Color tooltipColor(BuildContext context) => getColorTheme(context).inverseSurface;

  /// Text style of every chart tooltip, readable on [tooltipColor].
  static TextStyle tooltipTextStyle(BuildContext context) => TextStyle(color: getColorTheme(context).onInverseSurface);

  /// Builds a bottom title widget for the bar chart legend, with bounds checking.
  Widget _buildLegendBottom(double value, TitleMeta _) {
    final int index = value.toInt();
    if (index < 0 || index >= list.length) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.only(top: SizeForPadding.normal),
      constraints: const BoxConstraints(maxWidth: _legendMaxWidth),
      child: Text(
        list[index].xText,
        softWrap: true,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: SizeForText.tiny),
      ),
    );
  }
}

/// Returns FlBorderData with themed top/bottom borders for the given range.
FlBorderData getBorders(double min, double max) => FlBorderData(
  show: true,
  border: Border(
    top: BorderSide(color: getHorizontalLineColorBasedOnValue(max)),
    bottom: BorderSide(color: getHorizontalLineColorBasedOnValue(min)),
  ),
);

/// Returns a themed horizontal line color based on the numeric value.
Color getHorizontalLineColorBasedOnValue(double value) =>
    AppRouter.context!.colorTheme.colorBasedOnValue(value).withValues(alpha: _horizontalLineAlpha);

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
