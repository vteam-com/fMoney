import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/views/panels/charts/net_worth_chart.dart';
import 'package:money/widgets/charts/chart_event_model.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

import '../helpers/test_fixtures_helper.dart';

/// Theme whose roles all differ from the colors the events carry, so assertions prove the event color wins.
const MoneyThemeData _theme = MoneyThemeData(
  success: Colors.green,
  warning: Colors.amber,
  error: Colors.red,
  disabled: Colors.grey,
  quantityPositive: Colors.indigo,
  quantityNegative: Colors.orange,
  info: Colors.cyan,
);

void main() {
  setUp(() {
    resetTestData();
  });

  test('chartEventsFromEvents spans each event, colors it by category and sorts by begin date', () {
    final Category travel = Category(
      id: 5,
      name: 'Travel',
      type: CategoryType.expense,
      color: '#FF00FF00',
      data: Data(),
    );
    Data().categories.appendMoneyObject(travel);

    final List<ChartEvent> chartEvents = chartEventsFromEvents(<Event>[
      Event(
        id: 1,
        name: 'Ongoing',
        dateBegin: DateTime(2024, 5, 1),
        dateEnd: null,
        people: '',
        memo: '',
        data: Data(),
      ),
      Event(
        id: 2,
        name: 'Trip',
        categoryId: 5,
        dateBegin: DateTime(2023, 2, 1),
        dateEnd: DateTime(2023, 2, 10),
        people: '',
        memo: '',
        data: Data(),
      ),
    ], uncategorizedColor: Colors.blue);

    expect(chartEvents.map((ChartEvent e) => e.description), <String>['Trip', 'Ongoing']);
    expect(chartEvents.first.dates.min, DateTime(2023, 2, 1));
    expect(chartEvents.first.dates.max, DateTime(2023, 2, 10));
    expect(chartEvents.first.colorToUse(_theme), travel.getColorOrAncestorsColor());
    expect(chartEvents.last.dates.max, isNotNull);
    expect(chartEvents.last.colorToUse(_theme), Colors.blue);
  });

  test('cumulateTransactionPerDay totals each calendar day, adds event days and skips undated transactions', () {
    /// Returns a transaction of [amount] on [date].
    Transaction transaction(DateTime? date, double amount) =>
        Transaction(date: date)..fieldAmount.value.setAmount(amount);

    Data().events.appendMoneyObject(
      Event(id: 1, name: 'Move', dateBegin: DateTime(2024, 1, 3), dateEnd: null, people: '', memo: '', data: Data()),
    );

    final List<FlSpot> spots = Transactions.cumulateTransactionPerDay(<Transaction>[
      transaction(DateTime(2024, 1, 2, 18, 30), 5),
      transaction(DateTime(2024, 1, 1, 9), 10),
      transaction(null, 1000),
      transaction(DateTime(2024, 1, 1, 21), 20),
    ], Data());

    expect(spots.map((FlSpot spot) => spot.x), <double>[
      DateTime(2024, 1, 1).millisecondsSinceEpoch.toDouble(),
      DateTime(2024, 1, 2).millisecondsSinceEpoch.toDouble(),
      DateTime(2024, 1, 3).millisecondsSinceEpoch.toDouble(),
    ]);
    expect(spots.map((FlSpot spot) => spot.y), <double>[30, 35, 35]);
  });
}
