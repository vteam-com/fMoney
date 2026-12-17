import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/charts/chart_data_helper.dart';

/// A left-axis [TitleMeta] from [min] to [max] with labels every [interval].
TitleMeta _amountAxis({required double min, required double max, required double interval}) => TitleMeta(
  min: min,
  max: max,
  parentAxisSize: 400,
  axisPosition: 0,
  appliedInterval: interval,
  sideTitles: const SideTitles(showTitles: true),
  formattedValue: '',
  axisSide: AxisSide.left,
  rotationQuarterTurns: 0,
);

/// Whether [label] draws nothing.
bool _isEmpty(Widget label) => label is SizedBox && label.width == 0 && label.height == 0;

void main() {
  test('an axis end off the label interval gets no label, so it never overlaps the gridline label', () {
    final TitleMeta meta = _amountAxis(min: 4900000, max: 5422560, interval: 200000);

    expect(_isEmpty(getWidgetChartAmount(5422560, meta)), isTrue);
  });

  test('an axis end on the label interval, and every gridline, keep their label', () {
    final TitleMeta meta = _amountAxis(min: 0, max: 5400000, interval: 200000);

    expect(_isEmpty(getWidgetChartAmount(0, meta)), isFalse);
    expect(_isEmpty(getWidgetChartAmount(5400000, meta)), isFalse);
    expect(_isEmpty(getWidgetChartAmount(5200000, meta)), isFalse);
  });
}
