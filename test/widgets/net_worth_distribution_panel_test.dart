import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/currency_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/views/panels/charts/net_worth_distribution_panel.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Creates an open account named [name] of [type] opening with [balance] in [currency], whose ratio to the
  /// default currency is [ratio], and recalculates the balances as loading a file would.
  Account account(String name, AccountType type, double balance, {String currency = 'USD', double ratio = 1}) {
    if (currency != Constants.defaultCurrency && Data().currencies.getCurrencyFromSymbol(currency) == null) {
      Data().currencies.appendNewMoneyObject(
        Currency(id: -1, symbol: currency, name: currency, ratio: ratio, cultureCode: '', lastRatio: ratio),
        fireNotification: false,
      );
    }
    final Account account = createTestAccount(name)
      ..fieldType.value = type
      ..fieldCurrency.value = currency
      ..isOpen = true;
    account.fieldOpeningBalance.value.setAmount(balance);
    Data().recalculateBalances();
    return account;
  }

  /// Name and amount of each entry of [list], to compare in one expect.
  Map<String, num> sums(List<PairXYY> list) => <String, num>{for (final PairXYY e in list) e.xText: e.yValue1};

  /// How many flags of the country [id] show.
  int flags(String id) => find
      .byWidgetPredicate(
        (Widget w) =>
            w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/flags/$id.png',
      )
      .evaluate()
      .length;

  /// A spread like a real household's: investments, cash in two currencies, two properties and a credit card.
  void seedHousehold() {
    account('Brokerage', AccountType.investment, 4000000);
    account('401k', AccountType.retirement, 2000000);
    account('Bank CAD', AccountType.checking, 1000000, currency: 'CAD', ratio: 0.75);
    account('Bank EUR', AccountType.savings, 40000, currency: 'EUR', ratio: 1.25);
    account('Condo US', AccountType.asset, 2000000);
    account('Condo EU', AccountType.asset, 1000000, currency: 'EUR', ratio: 1.25);
    account('Visa', AccountType.credit, -5000);
  }

  test('sums by kind of account or by currency in the default currency, netting each slice\'s accounts', () {
    seedHousehold();
    account('Visa CAD', AccountType.credit, -20000, currency: 'CAD');
    account('Mortgage', AccountType.loan, -250000);
    final Iterable<Account> accounts = Data().accounts.iterableList();

    expect(sums(netWorthDistribution(accounts, DistributionGroupBy.type)), <String, num>{
      'Investment': 4000000 + 2000000,
      'Cash': 750000 + 50000 - 5000 - 15000,
      'Assets': 3250000 - 250000,
    });
    expect(sums(netWorthDistribution(accounts, DistributionGroupBy.currency)), <String, num>{
      'USD': 4000000 + 2000000 + 2000000 - 5000 - 250000,
      'CAD': 750000 - 15000,
      'EUR': 50000 + 1250000,
    });
    expect(sums(netWorthDistribution(accounts, DistributionGroupBy.both)), <String, num>{
      'Investment · USD': 4000000 + 2000000,
      'Cash · CAD': 750000 - 15000,
      'Cash · EUR': 50000,
      'Assets · USD': 2000000 - 250000,
      'Assets · EUR': 1250000,
      'Cash · USD': -5000,
    });
  });

  testWidgets('with both, rings each kind with its currencies, wide and narrow, without overflow', (
    WidgetTester tester,
  ) async {
    seedHousehold();

    for (final double width in <double>[1000, 360]) {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const NetWorthDistributionPanel(groupBy: DistributionGroupBy.both),
          ),
        ),
      );
      expect(find.byType(PieChart), findsOneWidget);
      final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
      expect(sums(donut.side.entries), <String, num>{'Investment': 6000000, 'Assets': 3250000, 'Cash': 800000});
      expect(donut.parts!.map(sums), <Map<String, num>>[
        <String, num>{'USD': 6000000},
        <String, num>{'USD': 2000000, 'EUR': 1250000},
        <String, num>{'CAD': 750000, 'EUR': 50000},
      ]);
      if (width == 1000) {
        // Each currency has its flag in the legend, and on its arc unless the arc is too small, as euro cash is
        expect(flags('us'), 2 + 2);
        expect(flags('ca'), 1 + 1);
        expect(flags('eu'), 2 + 1);
      }
      // The credit card nets the cash in dollars below zero, so it is listed, yet counted in the net worth
      expect(find.text('Below zero, not in the chart'), findsOneWidget);
      expect(find.text('Cash · USD'), findsOneWidget);
      expect(find.text('\$10,045,000.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('with both, pointing at a slice or a legend row highlights the slice, or all of a kind\'s', (
    WidgetTester tester,
  ) async {
    seedHousehold();
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.both));

    /// Indexes of the grown slices: Investment USD, Assets USD and EUR, then Cash CAD and EUR.
    List<int> grown() {
      final List<double> radii = <double>[
        for (final PieChartSectionData section in tester.widget<PieChart>(find.byType(PieChart)).data.sections)
          section.radius,
      ];
      final double smallest = radii.reduce(min);
      return <int>[
        for (int index = 0; index < radii.length; index++)
          if (radii[index] > smallest) index,
      ];
    }

    final Rect box = tester.getRect(find.byType(PieChart));
    final double outer = min(box.width, box.height) / 2 - 6;
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: box.topLeft);
    addTearDown(mouse.removePointer);

    /// Moves the mouse onto [finder]'s center, or [degrees] clockwise from three o'clock on the ring.
    Future<void> point({Finder? finder, double degrees = 0}) async {
      final double angle = degrees * pi / 180;
      await mouse.moveTo(
        finder == null ? box.center + Offset(cos(angle), sin(angle)) * outer * 0.8 : tester.getCenter(finder),
      );
      await tester.pumpAndSettle();
    }

    // Investment in dollars takes the first 215 degrees, then the assets, then the cash
    await point(degrees: 10);
    expect(grown(), <int>[0]);

    await point(finder: find.text('CAD'));
    expect(grown(), <int>[3]);

    await point(finder: find.text('Assets'));
    expect(grown(), <int>[1, 2]);

    await point(finder: find.text('Net worth'));
    expect(grown(), isEmpty);
  });

  testWidgets('shows the net worth in the middle of one donut, wide and narrow, without overflow', (
    WidgetTester tester,
  ) async {
    seedHousehold();

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    expect(find.byType(DonutChart), findsOneWidget);
    expect(find.text('Net worth'), findsOneWidget);
    expect(find.text('\$10,045,000.00'), findsOneWidget);
    expect(find.text('Below zero, not in the chart'), findsNothing);
    expect(tester.takeException(), isNull);

    await pumpTestApp(
      tester,
      services,
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 360, child: NetWorthDistributionPanel(groupBy: DistributionGroupBy.currency)),
      ),
    );
    expect(find.byType(DonutChart), findsOneWidget);
    expect(find.text('EUR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pointing at a slice of the single donut highlights it', (WidgetTester tester) async {
    seedHousehold();
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));

    final Rect box = tester.getRect(find.byType(PieChart));
    final double outer = min(box.width, box.height) / 2 - 6;
    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: box.topLeft);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(box.center + Offset(outer * 0.8, 10));
    await tester.pumpAndSettle();

    final List<double> radii = <double>[
      for (final PieChartSectionData section in tester.widget<PieChart>(find.byType(PieChart)).data.sections)
        section.radius,
    ];
    expect(radii.first, greaterThan(radii.last));
  });

  testWidgets('with both, folds a kind\'s smallest currencies into an "Other" part without a flag', (
    WidgetTester tester,
  ) async {
    final List<String> currencies = <String>['USD', 'CAD', 'EUR', 'GBP', 'JPY', 'CHF', 'AUD', 'MXN', 'BRL'];
    for (int index = 0; index < currencies.length; index++) {
      account(
        'Bank ${currencies[index]}',
        AccountType.checking,
        1000.0 * (currencies.length - index),
        currency: currencies[index],
      );
    }

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.both));

    /// The legend row showing [text].
    Finder row(String text) => find.ancestor(of: find.text(text), matching: find.byType(Row)).first;
    expect(find.descendant(of: row('Other (2)'), matching: find.byType(Image)), findsNothing);
    expect(find.descendant(of: row('CHF'), matching: find.byType(Image)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists a slice that nets below zero under the donut, and counts it in the net worth', (
    WidgetTester tester,
  ) async {
    account('Checking', AccountType.checking, 1000);
    account('Mortgage', AccountType.loan, -5000);

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    expect(find.text('Below zero, not in the chart'), findsOneWidget);
    expect(find.text('Assets'), findsOneWidget);
    expect(find.text('-\$5,000.00'), findsOneWidget);
    expect(find.text('-\$4,000.00'), findsOneWidget);
  });

  testWidgets('without balances shows a no-data message', (WidgetTester tester) async {
    account('Checking', AccountType.checking, 0);
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    expect(find.text('No data to display'), findsOneWidget);
  });
}
