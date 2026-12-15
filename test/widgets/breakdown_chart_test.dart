import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/charts/breakdown_chart.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  final List<PairXYY> mixed = <PairXYY>[PairXYY('Salary', 3000), PairXYY('Rent', -900), PairXYY('Food', -400)];

  /// Picks [viewAs] as the side panel header would, then lets the chart redraw.
  Future<void> pick(WidgetTester tester, ChartViewAs viewAs) async {
    PreferenceController.to.setChartViewAs(viewAs);
    await tester.pumpAndSettle();
  }

  testWidgets('shows bars first, then donuts or a Sankey as picked', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, BreakdownChart(list: mixed));
    expect(find.byType(BarChart), findsOneWidget);

    await pick(tester, ChartViewAs.pie);
    expect(find.byType(DonutChart), findsNWidgets(2));
    expect(find.textContaining('Money in'), findsOneWidget);
    expect(find.textContaining('Money out'), findsOneWidget);

    await pick(tester, ChartViewAs.sankey);
    expect(find.byType(SankeyWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a breakdown of one sign shows a single untitled donut whose legend lines up', (
    WidgetTester tester,
  ) async {
    PreferenceController.to.setChartViewAs(ChartViewAs.pie);
    await pumpTestApp(
      tester,
      services,
      BreakdownChart(list: <PairXYY>[PairXYY('Checking', 300), PairXYY('Savings', 100)]),
    );

    expect(find.byType(DonutChart), findsOneWidget);
    expect(find.textContaining('Money in'), findsNothing);
    expect(find.text('75%'), findsOneWidget);
    expect(tester.getTopRight(find.text('75%')).dx, moreOrLessEquals(tester.getTopRight(find.text('25%')).dx));
  });

  testWidgets('a selected item keeps its own chart for bars and splits its money for donuts', (
    WidgetTester tester,
  ) async {
    const Key overTime = Key('over_time');
    await pumpTestApp(
      tester,
      services,
      const BreakdownChart(
        list: <PairXYY>[],
        barChart: SizedBox(key: overTime),
      ),
    );
    expect(find.byKey(overTime), findsOneWidget);

    await pick(tester, ChartViewAs.pie);
    expect(find.byKey(overTime), findsNothing);
    expect(find.text('No data to display'), findsOneWidget);
  });

  testWidgets('narrow donuts put their legend underneath and keep only the shares', (WidgetTester tester) async {
    await pick(tester, ChartViewAs.pie);
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 400, height: 480, child: BreakdownChart(list: mixed)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(DonutChart), findsNWidgets(2));
    expect(find.text('Rent'), findsOneWidget);
    expect(find.textContaining('900'), findsNothing);
    expect(find.text('69%'), findsOneWidget);
  });

  testWidgets('maxBars keeps the largest bars, largest first, while the donut folds the rest into Other', (
    WidgetTester tester,
  ) async {
    // amounts less than 1 apart, so the order cannot come from whole units
    final List<PairXYY> payees = <PairXYY>[for (int i = 1; i <= 12; i++) PairXYY('P$i', -i / 10)];
    await pumpTestApp(tester, services, BreakdownChart(list: payees, maxBars: 3));

    expect(tester.widget<Chart>(find.byType(Chart)).list.map((PairXYY e) => e.xText), <String>['P12', 'P11', 'P10']);

    await pick(tester, ChartViewAs.pie);
    expect(find.text(breakdownOtherName(12 - breakdownMaxEntries + 1)), findsOneWidget);
  });
}
