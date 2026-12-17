import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/charts/chart_data_helper.dart';

void main() {
  group('chartXPosition', () {
    test('maps the axis span onto the plot width', () {
      expect(chartXPosition(100, 100, 200, 400), 0);
      expect(chartXPosition(150, 100, 200, 400), 200);
      expect(chartXPosition(200, 100, 200, 400), 400);
    });

    test('puts values before the axis start at the left edge', () {
      expect(chartXPosition(50, 100, 200, 400), 0);
    });

    test('puts every value at the left edge when the axis has no span', () {
      expect(chartXPosition(100, 100, 100, 400), 0);
      expect(chartXPosition(150, 100, 100, 400), 0);
    });
  });

  group('chartTitlesData', () {
    test('shows amounts on the left, the given titles below, and nothing on the top or right', () {
      final FlTitlesData titles = chartTitlesData(
        getBottomTitle: chartIndexedTitles(<String>['2024']),
        showBottomTitles: false,
        bottomInterval: 1,
      );
      expect(titles.topTitles.sideTitles.showTitles, isFalse);
      expect(titles.rightTitles.sideTitles.showTitles, isFalse);
      expect(titles.leftTitles.sideTitles.reservedSize, chartLeftTitlesReservedSize);
      expect(titles.bottomTitles.sideTitles.reservedSize, chartBottomTitlesReservedSize);
      expect(titles.bottomTitles.sideTitles.showTitles, isFalse);
      expect(titles.bottomTitles.sideTitles.interval, 1);
    });
  });

  group('chartIndexedTitles', () {
    final TitleMeta meta = TitleMeta(
      min: 0,
      max: 1,
      parentAxisSize: 100,
      axisPosition: 0,
      appliedInterval: 1,
      sideTitles: const SideTitles(),
      formattedValue: '',
      axisSide: AxisSide.bottom,
      rotationQuarterTurns: 0,
    );

    test('labels each index of the list and nothing off it', () {
      final GetTitleWidgetFunction titles = chartIndexedTitles(<String>['2024']);
      expect((titles(0, meta) as Text).data, '2024');
      expect(titles(-1, meta), isA<SizedBox>());
      expect(titles(1, meta), isA<SizedBox>());
    });

    test('builds each label with the given builder', () {
      final GetTitleWidgetFunction titles = chartIndexedTitles(
        <String>['2024'],
        buildLabel: (String label) => Text('<$label>'),
      );
      expect((titles(0, meta) as Text).data, '<2024>');
    });
  });
}
