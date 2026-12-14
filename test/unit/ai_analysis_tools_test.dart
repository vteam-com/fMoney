import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  final List<AiTool> tools = aiAnalysisTools(Data());

  setUp(() {
    resetTestData();
    bank = createTestAccount('Bank')
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
  });

  group('find_similar_payees', () {
    test('lists look-alike payees no alias maps yet, with their usage', () async {
      createAiTestTransaction(bank, payee: 'Amazon', amount: -10, date: DateTime(2024, 1, 2));
      createAiTestTransaction(bank, payee: 'AMAZON MKTP CA', amount: -25.5, date: DateTime(2024, 1, 3));
      createAiTestTransaction(bank, payee: 'AMAZON MKTP CA', amount: -4.5, date: DateTime(2024, 1, 4));
      createAiTestTransaction(bank, payee: 'Amazon.ca', amount: -7, date: DateTime(2024, 1, 5));
      createAiTestTransaction(bank, payee: 'Bell', amount: -60, date: DateTime(2024, 1, 6));
      final Payee amazon = Data().payees.getByName('Amazon')!;
      createTestAlias('Amazon.ca', amazon);
      Data().updateAll();

      final Map<String, dynamic> result = await runAiTool(tools, 'find_similar_payees', <String, dynamic>{
        'payee_id': amazon.uniqueId,
      });

      expect(result['payee'], 'Amazon');
      expect(result['similar'], <Map<String, dynamic>>[
        <String, dynamic>{
          'id': Data().payees.getByName('AMAZON MKTP CA')!.uniqueId,
          'name': 'AMAZON MKTP CA',
          'transactions': 2,
          'total': -30.0,
        },
      ]);
    });

    test('refuses an unknown payee id, pointing at list_payees', () async {
      expect(
        () => runAiTool(tools, 'find_similar_payees', <String, dynamic>{'payee_id': 999}),
        throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('list_payees'))),
      );
    });
  });

  group('budget_recommendation', () {
    test('computes the monthly income, spending, savings rate and largest categories of the years asked', () async {
      final Category salary = createTestCategory('Salary', CategoryType.income);
      final Category rent = createTestCategory('Rent');
      final Category food = createTestCategory('Food');
      for (int month = 1; month <= 12; month++) {
        createAiTestTransaction(
          bank,
          payee: 'Employer',
          amount: 3000,
          date: DateTime(2023, month, 2),
          category: salary,
        );
        createAiTestTransaction(bank, payee: 'Landlord', amount: -1000, date: DateTime(2023, month, 3), category: rent);
        createAiTestTransaction(bank, payee: 'Grocer', amount: -200, date: DateTime(2023, month, 4), category: food);
      }
      // Outside the years asked: left out.
      createAiTestTransaction(bank, payee: 'Car dealer', amount: -30000, date: DateTime(2020, 5, 1), category: food);
      // No category: not a budget candidate.
      createAiTestTransaction(bank, payee: 'Unknown', amount: -999, date: DateTime(2023, 6, 1));

      final Map<String, dynamic> result = await runAiTool(tools, 'budget_recommendation', <String, dynamic>{
        'year_from': 2023,
        'year_to': 2023,
      });

      expect(result['years'], '2023-2023');
      expect(result['projected_monthly_income'], 3000);
      expect(result['recommended_monthly_expense'], -1200);
      expect(result['savings_rate'], 0.6);
      final List<Map<String, dynamic>> expenses = (result['expense_categories'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(expenses.map((Map<String, dynamic> row) => row['category']), <String>['Rent', 'Food']);
      expect(expenses.first['frequency'], 'monthly');
      expect((expenses.first['monthly'] as num).abs(), greaterThan((expenses.last['monthly'] as num).abs()));
      expect((result['income_categories'] as List<dynamic>).single['category'], 'Salary');
    });

    test('says when the years asked have no categorized income or expense', () async {
      createAiTestTransaction(bank, payee: 'Unknown', amount: -50, date: DateTime.now());

      final Map<String, dynamic> recent = await runAiTool(tools, 'budget_recommendation', <String, dynamic>{});
      final int thisYear = DateTime.now().year;
      expect(recent['note'], 'No categorized income or expense from ${thisYear - 2} to $thisYear.');
    });
  });

  group('rental_pnl', () {
    late Category rent;
    late Category taxes;

    setUp(() {
      rent = createTestCategory('Rental:Rent', CategoryType.income);
      taxes = createTestCategory('Rental:Taxes');
      for (final (String name, int id) in <(String, int)>[('Duplex Sherbrooke', 1), ('Condo Montreal', 2)]) {
        Data().rentBuildings.appendMoneyObject(
          RentBuilding.fromJson(<String, dynamic>{
            'Id': id,
            'Name': name,
            'CategoryForIncome': rent.uniqueId,
            'CategoryForTaxes': taxes.uniqueId,
          }, Data()),
        );
      }
      createAiTestTransaction(bank, payee: 'Tenant', amount: 1200, date: DateTime(2023, 6, 1), category: rent);
      createAiTestTransaction(bank, payee: 'Tenant', amount: 1500, date: DateTime(2024, 6, 1), category: rent);
      createAiTestTransaction(bank, payee: 'City', amount: -400, date: DateTime(2024, 7, 1), category: taxes);
      Data().rentBuildings.onAllDataLoaded();
    });

    test('returns each year of the building named, oldest first, with income, expenses by kind and profit', () async {
      final Map<String, dynamic> result = await runAiTool(tools, 'rental_pnl', <String, dynamic>{
        'building': 'sherbrooke',
      });

      final Map<String, dynamic> duplex = (result['buildings'] as List<dynamic>).single as Map<String, dynamic>;
      expect(duplex['building'], 'Duplex Sherbrooke');
      expect(duplex['years'], <Map<String, dynamic>>[
        <String, dynamic>{
          'year': 2023,
          'income': 1200.0,
          'expenses': 0.0,
          'interest': 0.0,
          'maintenance': 0.0,
          'management': 0.0,
          'repairs': 0.0,
          'taxes': 0.0,
          'profit': 1200.0,
        },
        <String, dynamic>{
          'year': 2024,
          'income': 1500.0,
          'expenses': -400.0,
          'interest': 0.0,
          'maintenance': 0.0,
          'management': 0.0,
          'repairs': 0.0,
          'taxes': -400.0,
          'profit': 1100.0,
        },
      ]);
    });

    test('lists every building for only the year asked, and none when no name matches', () async {
      final Map<String, dynamic> result = await runAiTool(tools, 'rental_pnl', <String, dynamic>{'year': 2023});

      final List<Map<String, dynamic>> buildings = (result['buildings'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(buildings.map((Map<String, dynamic> b) => b['building']), <String>[
        'Duplex Sherbrooke',
        'Condo Montreal',
      ]);
      for (final Map<String, dynamic> building in buildings) {
        expect((building['years'] as List<dynamic>).map((dynamic y) => y['year']), <int>[2023]);
      }

      final Map<String, dynamic> none = await runAiTool(tools, 'rental_pnl', <String, dynamic>{'building': 'castle'});
      expect(none['buildings'], isEmpty);
    });
  });

  group('reconciled_balance', () {
    test('returns the balance, the reconciled balance and the difference still to reconcile', () async {
      bank.fieldOpeningBalance.value.setAmount(100);
      createAiTestTransaction(
        bank,
        payee: 'Deposit',
        amount: 50,
        date: DateTime(2024, 1, 2),
      ).fieldStatus.value = TransactionStatus.reconciled;
      createAiTestTransaction(bank, payee: 'Shop', amount: -20.25, date: DateTime(2024, 1, 3));
      Data().recalculateBalances();

      final Map<String, dynamic> result = await runAiTool(tools, 'reconciled_balance', <String, dynamic>{
        'account_id': bank.uniqueId,
      });

      expect(result, <String, dynamic>{
        'account': 'Bank',
        'balance': 129.75,
        'reconciled_balance': 150.0,
        'not_reconciled': -20.25,
      });
    });

    test('says investment and loan accounts are not reconciled', () async {
      for (final AccountType type in <AccountType>[AccountType.investment, AccountType.loan]) {
        final Account account = createTestAccount(type.name)..fieldType.value = type;

        final Map<String, dynamic> result = await runAiTool(tools, 'reconciled_balance', <String, dynamic>{
          'account_id': account.uniqueId,
        });

        expect(result, <String, dynamic>{
          'note': 'Investment and loan accounts are not reconciled.',
        }, reason: type.name);
      }
    });
  });

  test('find_transfer_matches says a transaction already a transfer cannot be matched', () async {
    final Account savings = createTestAccount('Savings');
    final Transaction out = createAiTestTransaction(bank, payee: '', amount: -500, date: DateTime(2024, 4, 1));
    final Transaction into = createAiTestTransaction(savings, payee: '', amount: 500, date: DateTime(2024, 4, 1));
    Data().convertDisconnectedTransactionsToTransfer(transaction: out, relatedTransaction: into);

    final Map<String, dynamic> result = await runAiTool(tools, 'find_transfer_matches', <String, dynamic>{
      'transaction_id': out.uniqueId,
    });

    expect(result, <String, dynamic>{
      'note': 'Transaction ${out.uniqueId} is already a transfer or is split; it cannot be matched.',
    });
  });
}
