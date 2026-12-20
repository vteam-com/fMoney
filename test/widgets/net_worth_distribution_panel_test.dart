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
import 'package:money/widgets/charts/chart_hatch_gradient_model.dart';
import 'package:money/widgets/pure/color_swatch_box_widget.dart';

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

  /// Slices on the ring.
  List<PieChartSectionData> slices() => (find.byType(PieChart).evaluate().single.widget as PieChart).data.sections;

  /// Whether the slice at [index] is in stripes of its own color.
  bool hatched(int index) {
    final PieChartSectionData slice = slices()[index];
    return slice.gradient is ChartHatchGradient && slice.gradient!.colors.first == slice.color;
  }

  /// How many legend swatches are striped.
  int stripedSwatches() =>
      find.byWidgetPredicate((Widget w) => w is ColorSwatchBox && w.gradient is ChartHatchGradient).evaluate().length;

  /// Opens the legend row showing [text], or closes it.
  Future<void> toggle(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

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

  testWidgets('sums each currency of each kind in the default currency, netting its accounts', (
    WidgetTester tester,
  ) async {
    seedHousehold();
    account('Visa CAD', AccountType.credit, -20000, currency: 'CAD');
    account('Mortgage', AccountType.loan, -250000);

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
    expect(sums(donut.side.entries), <String, num>{
      'Investment': 4000000 + 2000000,
      'Assets': 3250000 - 250000,
      'Cash': 750000 + 50000,
      'Credit': -5000 - 15000,
    });
    expect(donut.parts!.map(sums), <Map<String, num>>[
      <String, num>{'USD': 4000000 + 2000000},
      <String, num>{'USD': 2000000 - 250000, 'EUR': 1250000},
      <String, num>{'CAD': 750000, 'EUR': 50000},
      <String, num>{'CAD': -15000, 'USD': -5000},
    ]);
  });

  testWidgets('rings each kind with its currencies, wide and narrow, without overflow', (
    WidgetTester tester,
  ) async {
    seedHousehold();

    for (final double width in <double>[1400, 360]) {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type),
          ),
        ),
      );
      expect(find.byType(PieChart), findsOneWidget);
      final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
      // The credit card is a kind of its own, below zero, so it is on the ring in stripes of its kind's color
      expect(sums(donut.side.entries), <String, num>{
        'Investment': 6000000,
        'Assets': 3250000,
        'Cash': 800000,
        'Credit': -5000,
      });
      expect(donut.parts!.map(sums), <Map<String, num>>[
        <String, num>{'USD': 6000000},
        <String, num>{'USD': 2000000, 'EUR': 1250000},
        <String, num>{'CAD': 750000, 'EUR': 50000},
        <String, num>{'USD': -5000},
      ]);
      expect(
        <bool>[for (int index = 0; index < 6; index++) hatched(index)],
        <bool>[
          false,
          false,
          false,
          false,
          false,
          true,
        ],
      );
      if (width == 1400) {
        // The donut and its legend are centered together, as much room left of the ring as right of the legend
        final Rect panel = tester.getRect(find.byType(DonutChart));
        final Rect ring = tester.getRect(find.byType(PieChart));
        final Rect legend = tester.getRect(
          find.byWidgetPredicate((Widget w) => w is ConstrainedBox && w.constraints.maxWidth == 320),
        );
        expect(ring.left - panel.left, greaterThan(0));
        expect(ring.left - panel.left, moreOrLessEquals(panel.right - legend.right, epsilon: 1));
        // The legend starts closed, so only the kinds show, none striped since they are not on the ring
        expect(find.text('USD'), findsNothing);
        expect(stripedSwatches(), 0);
        // Each currency has its flag on its arc unless the arc is too small, as euro cash and the card are
        expect(<int>[flags('us'), flags('ca'), flags('eu')], <int>[2, 1, 1]);
        // and in the legend once its kind is open
        for (final String kind in <String>['Investment', 'Assets', 'Cash', 'Credit']) {
          await toggle(tester, kind);
        }
        expect(<int>[flags('us'), flags('ca'), flags('eu')], <int>[2 + 3, 1 + 1, 1 + 2]);
        // The card's currency is on the ring, so its swatch is striped like its slice
        expect(stripedSwatches(), 1);
      } else {
        // The rows opened stay open when the panel narrows
        expect(find.text('USD'), findsNWidgets(3));
      }
      expect(find.text('\$10,045,000.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('in a large window the donut keeps a comfortable size, centered with its legend', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(2000, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    seedHousehold();
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));

    final Rect panel = tester.getRect(find.byType(DonutChart));
    final Rect ring = tester.getRect(find.byType(PieChart));
    final Rect legend = tester.getRect(
      find.byWidgetPredicate((Widget w) => w is ConstrainedBox && w.constraints.maxWidth == 320),
    );
    expect(ring.width, 684);
    expect(ring.height, 684);
    // The room left over goes around the pair: as much above the ring as below, and left of it as right of the legend
    expect(ring.top - panel.top, moreOrLessEquals(panel.bottom - ring.bottom, epsilon: 1));
    expect(ring.left - panel.left, moreOrLessEquals(panel.right - legend.right, epsilon: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('pointing at a slice or a legend row highlights the slice, or all of a kind\'s', (
    WidgetTester tester,
  ) async {
    seedHousehold();
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));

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

    await toggle(tester, 'Cash');
    await point(finder: find.text('CAD'));
    expect(grown(), <int>[3]);

    await point(finder: find.text('Assets'));
    expect(grown(), <int>[1, 2]);

    await point(finder: find.text('Net worth'));
    expect(grown(), isEmpty);
  });

  /// A bank account in each of nine currencies, 9,000 in the first down to 1,000 in the last.
  void seedNineCurrencies() {
    final List<String> currencies = <String>['USD', 'CAD', 'EUR', 'GBP', 'JPY', 'CHF', 'AUD', 'MXN', 'BRL'];
    for (int index = 0; index < currencies.length; index++) {
      account(
        'Bank ${currencies[index]}',
        AccountType.checking,
        1000.0 * (currencies.length - index),
        currency: currencies[index],
      );
    }
  }

  /// Accounts all in dollars: investments, a bank account, a card, a condo with its mortgage, and a condo sold.
  void seedOneCurrency() {
    account('Brokerage', AccountType.investment, 4000);
    account('Checking', AccountType.checking, 1000);
    account('Visa', AccountType.credit, -500);
    account('Condo', AccountType.asset, 3000);
    account('Mortgage', AccountType.loan, -1200);
    account('Sold condo', AccountType.asset, 0.001);
  }

  testWidgets('with one currency, slices by kind only, each opening to its accounts, wide and narrow', (
    WidgetTester tester,
  ) async {
    seedOneCurrency();

    for (final double width in <double>[1000, 360]) {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type),
          ),
        ),
      );
      final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
      expect(sums(donut.side.entries), <String, num>{
        'Investment': 4000,
        // The sold condo's fraction of a cent still counts in the sum, though not as an account
        'Assets': 1800.001,
        'Cash': 1000,
        'Credit': -500,
      });
      expect(donut.parts, isNull);
      expect(<bool>[for (int index = 0; index < 4; index++) hatched(index)], <bool>[false, false, false, true]);
      expect(flags('us'), 0);
      expect(find.text('\$6,300.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    expect(find.text('Condo'), findsNothing);
    await toggle(tester, 'Assets');
    // Largest first, each with its share of the ring: 3,000 and 1,200 of 7,300
    expect(tester.getTopLeft(find.text('Condo')).dy, lessThan(tester.getTopLeft(find.text('Mortgage')).dy));
    expect(find.text('41%'), findsOneWidget);
    expect(find.text('16%'), findsOneWidget);
    // An account has no swatch, so its name starts where its row's swatch does
    expect(tester.getTopLeft(find.text('Condo')).dx, tester.getTopLeft(find.byType(ColorSwatchBox).at(1)).dx);
    expect(find.text('Brokerage'), findsNothing);
    // An account left with a fraction of a cent is as good as empty
    expect(find.text('Sold condo'), findsNothing);
    expect(tester.takeException(), isNull);

    await toggle(tester, 'Assets');
    expect(find.text('Condo'), findsNothing);
  });

  testWidgets('with one currency, pointing at a slice highlights it', (WidgetTester tester) async {
    seedOneCurrency();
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

  testWidgets('folds a kind\'s smallest currencies into an "Other" part without a flag', (
    WidgetTester tester,
  ) async {
    seedNineCurrencies();

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    await toggle(tester, 'Cash');

    /// The legend row showing [text], around the row of its name and chevron.
    Finder row(String text) => find.ancestor(of: find.text(text), matching: find.byType(Row)).at(1);
    expect(find.descendant(of: row('Other (2)'), matching: find.byType(Image)), findsNothing);
    expect(find.descendant(of: row('CHF'), matching: find.byType(Image)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clicking a kind opens its currencies, a currency its accounts, and clicking again closes them', (
    WidgetTester tester,
  ) async {
    seedHousehold();

    await pumpTestApp(
      tester,
      services,
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 360, child: NetWorthDistributionPanel(groupBy: DistributionGroupBy.type)),
      ),
    );
    expect(find.text('CAD'), findsNothing);

    await toggle(tester, 'Cash');
    expect(find.text('CAD'), findsOneWidget);
    expect(find.text('Bank CAD'), findsNothing);

    await toggle(tester, 'CAD');
    expect(find.text('Bank CAD'), findsOneWidget);
    expect(find.text('Bank EUR'), findsNothing);

    // Closing a kind closes what it opened
    await toggle(tester, 'Cash');
    expect(find.text('CAD'), findsNothing);
    expect(find.text('Bank CAD'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('draws a slice that nets below zero in stripes, as big as its amount without its sign', (
    WidgetTester tester,
  ) async {
    account('Checking', AccountType.checking, 1000);
    account('Mortgage', AccountType.loan, -5000);

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    final List<PieChartSectionData> sections = tester.widget<PieChart>(find.byType(PieChart)).data.sections;
    expect(<double>[for (final PieChartSectionData section in sections) section.value], <double>[5000, 1000]);
    expect(hatched(0), isTrue);
    expect(hatched(1), isFalse);
    // The legend keeps the sign, and each share is of the room on the ring
    expect(find.text('-\$5,000.00'), findsOneWidget);
    expect(find.text('83%'), findsOneWidget);
    expect(find.text('17%'), findsOneWidget);
    expect(find.text('-\$4,000.00'), findsOneWidget);

    // With room for the amounts, an account's shows in their column
    await toggle(tester, 'Assets');
    expect(find.text('Mortgage'), findsOneWidget);
    expect(find.text('-\$5,000.00'), findsNWidgets(2));
  });

  testWidgets('grouped by currency, splits each currency by kind, its flag on its row and on its largest part', (
    WidgetTester tester,
  ) async {
    seedHousehold();

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.currency));
    final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
    expect(sums(donut.side.entries), <String, num>{'USD': 7995000, 'EUR': 1300000, 'CAD': 750000});
    expect(donut.parts!.map(sums), <Map<String, num>>[
      <String, num>{'Investment': 6000000, 'Assets': 2000000, 'Credit': -5000},
      <String, num>{'Assets': 1250000, 'Cash': 50000},
      <String, num>{'Cash': 750000},
    ]);
    expect(
      <bool>[for (int index = 0; index < 6; index++) hatched(index)],
      <bool>[
        false,
        false,
        true,
        false,
        false,
        false,
      ],
    );
    // Each currency's flag shows on its legend row, and once on the ring, on its largest part
    expect(<int>[flags('us'), flags('eu'), flags('ca')], <int>[2, 2, 2]);
    expect(find.text('\$10,045,000.00'), findsOneWidget);

    await toggle(tester, 'USD');
    await toggle(tester, 'Credit');
    expect(find.text('Visa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grouped by currency with one currency, slices by kind only', (WidgetTester tester) async {
    seedOneCurrency();

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.currency));
    final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
    expect(donut.side.entries.map((PairXYY e) => e.xText), <String>['Investment', 'Assets', 'Cash', 'Credit']);
    expect(donut.parts, isNull);
  });

  testWidgets('grouped by currency, folds the smallest currencies into an "Other" without a flag', (
    WidgetTester tester,
  ) async {
    seedNineCurrencies();

    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.currency));
    final DonutChart donut = tester.widget<DonutChart>(find.byType(DonutChart));
    expect(donut.side.folded, isTrue);
    expect(donut.side.entries.last.xText, 'Other (2)');
    // The two smallest, in Mexican pesos and Brazilian reals, summed by kind
    expect(sums(donut.parts!.last), <String, num>{'Cash': 2000 + 1000});

    /// The legend row showing [text], around the row of its name and chevron.
    Finder row(String text) => find.ancestor(of: find.text(text), matching: find.byType(Row)).at(1);
    expect(find.descendant(of: row('Other (2)'), matching: find.byType(Image)), findsNothing);
    expect(find.descendant(of: row('CHF'), matching: find.byType(Image)), findsOneWidget);

    // Its kinds list the accounts of the currencies it folds
    await toggle(tester, 'Other (2)');
    await toggle(tester, 'Cash');
    expect(find.text('Bank MXN'), findsOneWidget);
    expect(find.text('Bank BRL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without balances shows a no-data message', (WidgetTester tester) async {
    account('Checking', AccountType.checking, 0);
    await pumpTestApp(tester, services, const NetWorthDistributionPanel(groupBy: DistributionGroupBy.type));
    expect(find.text('No data to display'), findsOneWidget);
  });
}
