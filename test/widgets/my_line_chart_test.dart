import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/charts/my_line_chart.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Milliseconds since epoch of [year]/[month]/1, the x unit of a [MyLineChart].
double _ms(int year, int month) => DateTime(year, month).millisecondsSinceEpoch.toDouble();

/// Pumps a [MyLineChart] of [points] and returns its chart data.
Future<LineChartData> _pumpLine(WidgetTester tester, List<FlSpot> points) async {
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      home: Scaffold(
        body: SizedBox(width: 600, height: 300, child: MyLineChart(dataPoints: points, showDots: true)),
      ),
    ),
  );
  return tester.widget<LineChart>(find.byType(LineChart)).data;
}

/// Theme colors the chart picks its line color from.
MoneyThemeData _theme(WidgetTester tester) => tester.element(find.byType(MyLineChart)).colorTheme;

/// Bottom-axis metadata for a date axis spanning [min] to [max].
TitleMeta _dateAxis(LineChartData data, double min, double max) => TitleMeta(
  min: min,
  max: max,
  parentAxisSize: 600,
  axisPosition: 0,
  appliedInterval: 1,
  sideTitles: data.titlesData.bottomTitles.sideTitles,
  formattedValue: '',
  axisSide: AxisSide.bottom,
  rotationQuarterTurns: 0,
);

void main() {
  testWidgets('no data points show the no-data message', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MyLineChart(dataPoints: <FlSpot>[], showDots: false)),
      ),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.noDataToDisplay)), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('the line color follows the trend of the values', (WidgetTester tester) async {
    Color colorOf(LineChartData data) => data.lineBarsData.single.color!;

    final LineChartData up = await _pumpLine(tester, <FlSpot>[FlSpot(_ms(2024, 2), 20), FlSpot(_ms(2024, 1), 10)]);
    expect(colorOf(up), _theme(tester).success);

    final LineChartData down = await _pumpLine(tester, <FlSpot>[FlSpot(_ms(2024, 1), 20), FlSpot(_ms(2024, 2), 10)]);
    expect(colorOf(down), _theme(tester).error);

    final LineChartData negative = await _pumpLine(tester, <FlSpot>[
      FlSpot(_ms(2024, 1), -20),
      FlSpot(_ms(2024, 2), -10),
    ]);
    expect(colorOf(negative), _theme(tester).warning);

    final LineChartData single = await _pumpLine(tester, <FlSpot>[FlSpot(_ms(2024, 1), 5)]);
    expect(colorOf(single), _theme(tester).disabled);
  });

  testWidgets('the date axis labels inner ticks only, as year and month', (WidgetTester tester) async {
    final LineChartData data = await _pumpLine(tester, <FlSpot>[FlSpot(_ms(2024, 1), 1), FlSpot(_ms(2024, 6), 2)]);
    final TitleMeta meta = _dateAxis(data, _ms(2024, 1), _ms(2024, 6));
    final GetTitleWidgetFunction label = data.titlesData.bottomTitles.sideTitles.getTitlesWidget;

    expect(label(_ms(2024, 1), meta), isA<SizedBox>());
    expect(label(_ms(2024, 6), meta), isA<SizedBox>());
    expect((label(_ms(2024, 3), meta) as Text).data, '2024\nMar');
  });

  testWidgets('the tooltip shows the date and amount of each touched point', (WidgetTester tester) async {
    final LineChartData data = await _pumpLine(tester, <FlSpot>[FlSpot(_ms(2024, 1), 1), FlSpot(_ms(2024, 3), 42)]);
    final LineChartBarData bar = data.lineBarsData.single;
    final LineTouchTooltipData tooltip = data.lineTouchData.touchTooltipData;
    final LineBarSpot touched = LineBarSpot(bar, 0, bar.spots.last);
    final BuildContext context = tester.element(find.byType(MyLineChart));

    final List<LineTooltipItem?> items = tooltip.getTooltipItems(<LineBarSpot>[touched]);
    expect(items.single!.text, startsWith('2024-03-01\n'));
    expect(items.single!.text, contains('42'));
    expect(items.single!.textStyle, Chart.tooltipTextStyle(context));
    expect(tooltip.getTooltipColor(touched), Chart.tooltipColor(context));
  });

  test('formatDate shows the year above the month', () {
    expect(formatDate(DateTime(2025, 11, 20)), '2025\nNov');
  });
}
