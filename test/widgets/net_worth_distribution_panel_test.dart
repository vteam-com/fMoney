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
