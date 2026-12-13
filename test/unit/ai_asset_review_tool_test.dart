import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  late Category gains;
  late Category repairs;
  late List<AiTool> tools;

  /// Returns an open USD account named [name] of [type].
  Account openAccount(String name, AccountType type) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

  /// Records [amount] going from [from] into [to] on [date], linked as one transfer.
  void transfer(Account from, Account to, double amount, DateTime date) {
    Data().convertDisconnectedTransactionsToTransfer(
      transaction: createAiTestTransaction(to, payee: '', amount: amount, date: date),
      relatedTransaction: createAiTestTransaction(from, payee: '', amount: -amount, date: date),
    );
  }

  /// Runs review_asset_account on [account], or on every asset account when it is null.
  Future<Map<String, dynamic>> review([Account? account]) => runAiTool(tools, 'review_asset_account', <String, dynamic>{
    if (account != null) 'account_id': account.uniqueId,
  });

  /// Returns the problems of [result] of [kind].
  List<Map<String, dynamic>> problemsOf(Map<String, dynamic> result, String kind) =>
      (result['problems'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where((Map<String, dynamic> p) => p['kind'] == kind)
          .toList();

  /// Returns the kinds of the problems of [result], in order.
  List<String> kindsOf(Map<String, dynamic> result) =>
      (result['problems'] as List<dynamic>).map((dynamic p) => p['kind'] as String).toList();

  setUp(() {
    resetTestData();
    tools = aiAnalysisTools(AiFoundTransactions());
    bank = openAccount('Bank of America', AccountType.checking);
    repairs = createTestCategory('Transport:Vehicules:TBIRD:Repairs');
    gains = createTestCategory('Investments:Long-Term Capital Gains', CategoryType.investment);
  });

  group('a collectible car bought, repaired and sold', () {
    late Account car;
    late Transaction transmission;
    late Transaction repairPaid;
    late Transaction sale;
    late Transaction deposit;
    late Transaction profit;

    setUp(() {
      car = openAccount('Vehicle:TBird', AccountType.asset);
      transfer(openAccount('Savings', AccountType.savings), car, 8000, DateTime(1999, 9, 8));
      repairPaid = createAiTestTransaction(
        bank,
        payee: 'Bellevue Transmission',
        amount: -2123.55,
        date: DateTime(2000, 4, 3),
        category: repairs,
      );
      transmission = createAiTestTransaction(car, payee: '', amount: 2200, date: DateTime(2000, 4, 19));
      createAiTestTransaction(car, payee: 'Frank TBird Man', amount: 1000, date: DateTime(2000, 7, 5));
      sale = createAiTestTransaction(car, payee: 'Kelly Walkins', amount: -16000, date: DateTime(2019, 6, 28));
      deposit = createAiTestTransaction(bank, payee: 'Kelly Walkins', amount: 16000, date: DateTime(2019, 6, 28));
      profit = createAiTestTransaction(car, payee: 'Profit', amount: 4800, date: DateTime(2019, 6, 29));
    });

    test('shows every line with its running balance and kind in a table', () async {
      final Map<String, dynamic> result = await review(car);

      final String table = result['table'] as String;
      expect(table, contains('| 1999-09-08 | Savings | 8000.0 | 8000.0 | transfer_in |'));
      expect(table, contains('| Kelly Walkins | -16000.0 | -4800.0 | out_no_destination |'));
      expect(table, contains('| Profit | 4800.0 | 0.0 | in_no_source |'));
      expect(result['balance'], 0);
      expect(result['value_changes'], -8000);
    });

    test('proposes linking the sale to its deposit', () async {
      final Map<String, dynamic> problem = problemsOf(await review(car), 'not_linked').single;

      expect(problem['transaction']['id'], sale.uniqueId);
      expect(problem['fix'], 'link_transfer ${sale.uniqueId} with ${deposit.uniqueId}.');
    });

    test('flags a repair counted twice and says how each answer keeps the balance', () async {
      final Map<String, dynamic> problem = problemsOf(await review(car), 'counted_twice').single;

      expect(problem['transaction']['id'], transmission.uniqueId);
      expect(problem['payment']['id'], repairPaid.uniqueId);
      expect(problem['if_repair'], contains('${profit.uniqueId} from 4800.0 to 7000.0'));
      expect(problem['if_improvement'], contains('to 2123.55'));
      expect(problem['if_improvement'], contains('from 4800.0 to 4876.45'));
    });

    test('asks for a gain category once the asset is sold', () async {
      final Map<String, dynamic> problem = problemsOf(await review(car), 'gain_without_category').single;

      expect((problem['transactions'] as List<dynamic>).map((dynamic t) => t['id']), contains(profit.uniqueId));
      expect((problem['gain_categories'] as List<dynamic>).single['id'], gains.uniqueId);
    });
  });

  test('a sale shared among owners: below zero and money out with no destination, nothing counted twice', () async {
    final Account sixplex = openAccount('RealEstate:Quebec:Sixplex', AccountType.asset);
    transfer(bank, sixplex, 100000, DateTime(2005, 4, 12));
    // Spending that names the building but has nothing to do with the sale price.
    createAiTestTransaction(
      bank,
      payee: 'Hydro',
      amount: -800,
      date: DateTime(2024, 10, 1),
      category: createTestCategory('House:Canada:Sixplex:Utilities'),
    );
    createAiTestTransaction(sixplex, payee: 'Sold to Huot', amount: 810000, date: DateTime(2024, 10, 4));
    createAiTestTransaction(sixplex, payee: 'Remax', amount: -40000, date: DateTime(2024, 10, 5));
    for (final String owner in <String>['Dany', 'Nancy', 'JP']) {
      createAiTestTransaction(sixplex, payee: '1/3 $owner', amount: -300000, date: DateTime(2024, 10, 15));
    }

    final Map<String, dynamic> result = await review(sixplex);

    expect(kindsOf(result), <String>['below_zero', 'no_destination']);
    expect(problemsOf(result, 'below_zero').single['problem'], contains('ends at -30000.0'));
    expect(
      (problemsOf(result, 'no_destination').single['transactions'] as List<dynamic>).map((dynamic t) => t['payee']),
      <String>['1/3 Dany', '1/3 Nancy', '1/3 JP'],
    );
  });

  test('an asset kept at market value has no problem', () async {
    final Account condo = openAccount('RealEstate:Kirkland:Condo', AccountType.asset);
    transfer(bank, condo, 252505.05, DateTime(2010, 11, 2));
    createAiTestTransaction(condo, payee: 'Market Value', amount: 400000, date: DateTime(2011));
    createAiTestTransaction(condo, payee: 'Market Value', amount: -50000, date: DateTime(2012));

    final Map<String, dynamic> result = await review(condo);

    expect(result['problems'], isEmpty);
    expect(result['value_changes'], 350000);
  });

  test('without an account, lists every asset account with the kinds of its problems', () async {
    final Account condo = openAccount('Condo', AccountType.asset);
    transfer(bank, condo, 1000, DateTime(2020));
    final Account boat = openAccount('Boat', AccountType.asset)..isOpen = false;
    createAiTestTransaction(boat, payee: 'Market Value', amount: 500, date: DateTime(2020));

    final List<dynamic> accounts = (await review())['asset_accounts'] as List<dynamic>;

    expect(accounts.map((dynamic a) => a['name']), <String>['Condo', 'Boat']);
    expect(accounts.map((dynamic a) => a['problems']), <List<String>>[
      <String>[],
      <String>['closed_not_zero'],
    ]);
  });
}
