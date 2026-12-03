import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/widgets/charts/chart_widget.dart';

/// Pumps a [Chart] of two months inside a box [height] pixels tall.
Future<void> _pumpChart(WidgetTester tester, double height) => tester.pumpWidget(
  MaterialApp(
    navigatorKey: AppRouter.navigatorKey,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 800,
          height: height,
          child: Chart(list: <PairXYY>[PairXYY('2026-10', 100), PairXYY('2026-11', -50)]),
        ),
      ),
    ),
  ),
);

/// Whether the chart shows its bottom month labels.
bool _showsBottomTitles(WidgetTester tester) =>
    tester.widget<BarChart>(find.byType(BarChart)).data.titlesData.bottomTitles.sideTitles.showTitles;

void main() {
  testWidgets('a chart squeezed shorter than its bottom labels hides them instead of overflowing', (
    WidgetTester tester,
  ) async {
    await _pumpChart(tester, 43);

    expect(tester.takeException(), isNull);
    expect(_showsBottomTitles(tester), isFalse);
  });

  testWidgets('a chart with room shows its bottom labels', (WidgetTester tester) async {
    await _pumpChart(tester, 400);

    expect(tester.takeException(), isNull);
    expect(_showsBottomTitles(tester), isTrue);
  });
}
