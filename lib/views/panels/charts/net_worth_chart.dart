import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/views/panels/charts/stock_chart.dart';
import 'package:money/widgets/charts/chart_event_model.dart';
import 'package:money/widgets/charts/my_line_chart.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// A stateful widget for net worth chart.
class NetWorthChart extends StatefulWidget {
  const NetWorthChart({
    super.key,
    required this.minYear,
    required this.maxYear,
  });

  final int maxYear;
  final int minYear;

  @override
  State<NetWorthChart> createState() => _NetWorthChartState();
}

/// State for net worth chart.
class _NetWorthChartState extends State<NetWorthChart> {
  final List<FlSpot> _yearMonthDataPoints = <FlSpot>[];

  @override
  void initState() {
    super.initState();

    _yearMonthDataPoints.addAll(
      netWorthDataPoints().where(
        (FlSpot entry) => isBetweenOrEqual(
          DateTime.fromMillisecondsSinceEpoch(entry.x.toInt()).year,
          widget.minYear,
          widget.maxYear,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return buildNetWorthLineChart(
      context,
      dataPoints: _yearMonthDataPoints,
      activities: getMilestonesEvents(
        Data().transactions.getListFlattenSplitsInYearRange(
          minYear: widget.minYear,
          maxYear: widget.maxYear,
          where: (Transaction t) => t.isTransfer == false,
        ),
        uncategorizedColor: context.colorTheme.info,
      ),
    );
  }
}

/// Net worth at the end of each month, from all the transactions except transfers, which only move money around.
List<FlSpot> netWorthDataPoints() => Transactions.cumulateTransactionPerDay(
  Data().transactions.iterableList().where((Transaction t) => t.isTransfer == false).toList(),
  Data(),
);

/// Line of the net worth [dataPoints], without dots, with [activities] painted over the time they span.
Widget buildNetWorthLineChart(
  BuildContext context, {
  required List<FlSpot> dataPoints,
  required List<ChartEvent> activities,
}) {
  return Stack(
    alignment: Alignment.topCenter,
    children: <Widget>[
      if (dataPoints.isNotEmpty)
        lineChartOverlay(
          PaintActivities(
            activities: activities,
            minX: dataPoints.first.x,
            maxX: dataPoints.last.x,
            theme: context.colorTheme,
          ),
        ),
      MyLineChart(dataPoints: dataPoints, showDots: false),
    ],
  );
}

/// Converts [events] to chart events spanning each event's begin and end dates (today while it
/// has no end), colored by the event's category ([uncategorizedColor] without one) and sorted by begin date.
List<ChartEvent> chartEventsFromEvents(Iterable<Event> events, {required Color uncategorizedColor}) {
  final List<ChartEvent> chartEvents = events.map((Event event) {
    final Category? category = Data().categories.get(event.fieldCategoryId.value);
    return ChartEvent(
      dates: DateRange(
        min: event.fieldDateBegin.value!,
        max: event.fieldDateEnd.value ?? DateTime.now(),
      ),
      amount: 0,
      quantity: 1,
      colorBasedOnQuantity: false, // use Amount
      description: event.fieldName.value,
      color: category?.getColorOrAncestorsColor() ?? uncategorizedColor,
    );
  }).toList();
  chartEvents.sort((ChartEvent a, ChartEvent b) => a.dates.min!.compareTo(b.dates.min!));
  return chartEvents;
}

/// Extracts milestone events from transactions for chart display; [uncategorizedColor] colors events without a category.
List<ChartEvent> getMilestonesEvents(List<Transaction> transactions, {required Color uncategorizedColor}) {
  if (PreferenceController.to.netWorthEventThreshold == 0) {
    return chartEventsFromEvents(Data().events.iterableList(), uncategorizedColor: uncategorizedColor);
  }

  // Calculate Z-scores for outlier detection based on amount
  final List<double> amounts = transactions.map((Transaction t) => t.fieldAmount.value.asDouble()).toList();
  if (amounts.isEmpty) {
    // nothing to work on;
    return <ChartEvent>[];
  }

  // Find outlier events
  final List<ChartEvent> milestoneTransactions = <ChartEvent>[];
  final double mean = amounts.reduce((double a, double b) => a + b) / amounts.length;
  final double variance =
      amounts.map((double amount) => (amount - mean) * (amount - mean)).reduce((double a, double b) => a + b) /
      amounts.length;
  final double stdDev = sqrt(variance);

  final List<double> zScores = amounts.map((double amount) => stdDev == 0 ? 0.0 : (amount - mean) / stdDev).toList();

  for (int i = 0; i < transactions.length; i++) {
    final double zScore = zScores[i];
    if (zScore.abs() >= PreferenceController.to.netWorthEventThreshold) {
      final Transaction t = transactions[i];
      milestoneTransactions.add(
        ChartEvent(
          dates: DateRange(min: t.fieldDateTime.value!),
          amount: t.fieldAmount.value.asDouble(),
          quantity: 1,
          colorBasedOnQuantity: false, // use Amount
          description: t.oneLinePayeeAndDescription,
        ),
      );
    }
  }
  milestoneTransactions.sort(
    (ChartEvent a, ChartEvent b) => sortByDate(a.dates.min, b.dates.min, true),
  );
  return milestoneTransactions;
}
