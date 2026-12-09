import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps a header [width] pixels wide, on the Chart tab, offering the chart types when [showChartViewAs] and
  /// a choice of [currencyChoices].
  Future<void> pumpHeader(
    WidgetTester tester,
    double width, {
    bool showChartViewAs = true,
    List<String> currencyChoices = const <String>[],
  }) async {
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: SidePanelHeader(
            isExpanded: true,
            onExpanded: (bool _) {},
            subViewSelected: SidePanelSubViewEnum.chart,
            showChartViewAs: showChartViewAs,
            subViewSelectionChanged: (SidePanelSubViewEnum _) {},
            currencyChoices: currencyChoices,
            currencySelected: 0,
            currentSelectionChanged: (int _) {},
            sidePanelSupport: SidePanelSupport(
              onDetails: ({required List<int> selectedIds}) => const SizedBox(),
              onChart: ({required List<int> selectedIds, required bool showAsNativeCurrency}) => const SizedBox(),
            ),
            actionButtons: (bool _) => <Widget>[],
          ),
        ),
      ),
    );
    // The test window is narrower than the widest header
    tester.view.physicalSize = Size(width, testWindowSize.height);
    await tester.pumpAndSettle();
  }

  testWidgets('a wide header names the chart types, and picking one remembers it', (WidgetTester tester) async {
    await pumpHeader(tester, 1300);

    expect(find.text('Bar'), findsOneWidget);
    await tester.tap(find.text('Pie'));
    await tester.pumpAndSettle();
    expect(PreferenceController.to.chartViewAs, ChartViewAs.pie);
  });

  testWidgets('a narrow header shows the chart types as icons with tooltips', (WidgetTester tester) async {
    await pumpHeader(tester, 900);

    expect(find.text('Bar'), findsNothing);
    expect(find.byIcon(CupertinoIcons.chart_pie), findsOneWidget);
    expect(find.byTooltip('Money flow'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.arrow_branch));
    await tester.pumpAndSettle();
    expect(PreferenceController.to.chartViewAs, ChartViewAs.sankey);
  });

  testWidgets('the chart types are hidden when the chart has none', (WidgetTester tester) async {
    await pumpHeader(tester, 1300, showChartViewAs: false);

    expect(find.byIcon(CupertinoIcons.chart_pie), findsNothing);
  });

  testWidgets('a narrow header with every selector fits: the tabs turn into icons too', (WidgetTester tester) async {
    await pumpHeader(tester, 620, currencyChoices: const <String>['EUR', 'USD']);

    expect(tester.takeException(), isNull);
    expect(find.text('Chart'), findsNothing);
    expect(find.byTooltip('Chart'), findsOneWidget);
  });

  testWidgets('a header narrower than all its icons scrolls instead of overflowing', (WidgetTester tester) async {
    await pumpHeader(tester, 380, currencyChoices: const <String>['EUR', 'USD']);

    expect(tester.takeException(), isNull);
  });
}
