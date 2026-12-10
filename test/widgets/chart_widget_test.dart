import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

import '../helpers/test_fixtures_helper.dart';

/// Pumps a [Chart] of [list] (two months by default) inside a box [height] pixels tall.
Future<void> _pumpChart(WidgetTester tester, double height, [List<PairXYY>? list]) => tester.pumpWidget(
  MaterialApp(
    navigatorKey: AppRouter.navigatorKey,
    scaffoldMessengerKey: SnackBarService.scaffoldKey,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 800,
          height: height,
          child: Chart(list: list ?? <PairXYY>[PairXYY('2026-10', 100), PairXYY('2026-11', -50)]),
        ),
      ),
    ),
  ),
);

/// Returns the bar chart data the [Chart] built.
BarChartData _barData(WidgetTester tester) => tester.widget<BarChart>(find.byType(BarChart)).data;

/// A bar touch response at the chart origin, over [spot] (none when null).
BarTouchResponse _touch([BarTouchedSpot? spot]) =>
    BarTouchResponse(touchLocation: Offset.zero, touchChartCoordinate: Offset.zero, spot: spot);

/// Whether the chart shows its bottom month labels.
bool _showsBottomTitles(WidgetTester tester) => _barData(tester).titlesData.bottomTitles.sideTitles.showTitles;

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

  testWidgets('hovering a chart while it animates to fewer bars does not crash', (WidgetTester tester) async {
    /// Returns [count] monthly bars.
    List<PairXYY> bars(int count) => <PairXYY>[for (int i = 0; i < count; i++) PairXYY('m$i', 100 + i)];

    await _pumpChart(tester, 400, bars(17));
    await _pumpChart(tester, 400, bars(16));

    // Mid-animation, enter the chart over its last bars
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(const Offset(790, 200));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty list shows the no-data message', (WidgetTester tester) async {
    await _pumpChart(tester, 400, <PairXYY>[]);

    expect(find.text(AppL10n.tr(AppTranslationKeys.noDataToDisplay)), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('a second value draws a second bar in the info color, inside the axis range', (
    WidgetTester tester,
  ) async {
    await _pumpChart(tester, 400, <PairXYY>[PairXYY('2026-10', 100, 250), PairXYY('2026-11', 50, -120)]);
    final BarChartData data = _barData(tester);
    final MoneyThemeData theme = tester.element(find.byType(Chart)).colorTheme;

    expect(data.barGroups.first.barRods.map((BarChartRodData rod) => rod.toY), <double>[100, 250]);
    expect(data.barGroups.first.barRods.last.color, theme.info);
    expect(data.maxY, greaterThanOrEqualTo(250));
    expect(data.minY, lessThanOrEqualTo(-120));
  });

  testWidgets('the tooltip names the bar and its amount', (WidgetTester tester) async {
    await _pumpChart(tester, 400);
    final BarChartData data = _barData(tester);
    final BarChartGroupData group = data.barGroups.last;
    final BuildContext context = tester.element(find.byType(Chart));

    final BarTooltipItem item = data.barTouchData.touchTooltipData.getTooltipItem(group, 1, group.barRods.first, 0)!;
    expect(item.text, startsWith('2026-11\n'));
    expect(item.text, contains('50'));
    expect(item.textStyle, Chart.tooltipTextStyle(context));
    expect(data.barTouchData.touchTooltipData.getTooltipColor(group), Chart.tooltipColor(context));
  });

  testWidgets('a long press on a bar copies its tooltip text', (WidgetTester tester) async {
    final List<String> copied = recordClipboard(tester);
    await _pumpChart(tester, 400);
    final BarChartData data = _barData(tester);
    final BarChartGroupData group = data.barGroups.first;
    final BaseTouchCallback<BarTouchResponse> touch = data.barTouchData.touchCallback!;
    const FlLongPressStart longPress = FlLongPressStart(LongPressStartDetails());

    // A long press outside any bar, or another gesture, copies nothing.
    touch(longPress, null);
    touch(longPress, _touch());
    touch(
      FlTapUpEvent(TapUpDetails(kind: PointerDeviceKind.touch)),
      _touch(),
    );
    await tester.pump();
    expect(copied, isEmpty);

    touch(
      longPress,
      _touch(BarTouchedSpot(group, 0, group.barRods.first, 0, null, -1, const FlSpot(0, 100), Offset.zero)),
    );
    // One frame for the clipboard to answer, one for the confirmation snack bar to appear.
    await tester.pump();
    await tester.pump();

    expect(copied.single, startsWith('2026-10\n'));
    expect(find.text(AppL10n.tr(AppTranslationKeys.copiedToClipboard)), findsOneWidget);
    await dismissSnackBars(tester);
  });
}
