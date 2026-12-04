import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/charts/breakdown_chart.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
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

  testWidgets('shows bars first, then donuts or a Sankey as picked, and remembers the pick', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, BreakdownChart(list: mixed));
    expect(find.byType(BarChart), findsOneWidget);

    await tester.tap(find.text('Pie'));
    await tester.pumpAndSettle();
    expect(find.byType(DonutChart), findsNWidgets(2));
    expect(find.textContaining('Money in'), findsOneWidget);
    expect(find.textContaining('Money out'), findsOneWidget);
    expect(PreferenceController.to.chartViewAs, ChartViewAs.pie);

    await tester.tap(find.text('Sankey'));
    await tester.pumpAndSettle();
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

    await tester.tap(find.text('Pie'));
    await tester.pumpAndSettle();
    expect(find.byKey(overTime), findsNothing);
    expect(find.text('No chart to display'), findsOneWidget);
  });
}
