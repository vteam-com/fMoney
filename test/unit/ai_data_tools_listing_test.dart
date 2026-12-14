import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  late Account savings;
  late Category groceries;
  late Category restaurants;
  late Category salary;
  final List<AiTool> tools = aiDataTools(Data());

  /// Returns the `rows` of a tool [result].
  List<Map<String, dynamic>> rowsOf(Map<String, dynamic> result) =>
      (result['rows'] as List<dynamic>).cast<Map<String, dynamic>>();

  /// Returns the `groups` of a summarize_transactions [result].
  List<Map<String, dynamic>> groupsOf(Map<String, dynamic> result) =>
      (result['groups'] as List<dynamic>).cast<Map<String, dynamic>>();

  setUp(() {
    resetTestData();
    bank = createTestAccount('Bank');
    savings = createTestAccount('Savings');
    groceries = createTestCategory('Food:Groceries');
    restaurants = createTestCategory('Food:Restaurants');
    salary = createTestCategory('Salary', CategoryType.income);
    createAiTestTransaction(bank, payee: 'Metro', amount: -80, date: DateTime(2024, 1, 5), category: groceries);
    createAiTestTransaction(bank, payee: 'Metro', amount: -40.5, date: DateTime(2024, 2, 6), category: groceries);
    createAiTestTransaction(bank, payee: 'Bistro', amount: -300, date: DateTime(2024, 2, 20), category: restaurants);
    createAiTestTransaction(bank, payee: 'Employer', amount: 2000, date: DateTime(2024, 1, 25), category: salary);
    Data().updateAll();
  });

  test('list_categories finds categories by part of their name, sorted, with type and usage', () async {
    final Map<String, dynamic> result = await runAiTool(tools, 'list_categories', <String, dynamic>{
      'search': 'FOOD',
    });

    expect(result['total_matches'], 2);
    expect(rowsOf(result), <Map<String, dynamic>>[
      <String, dynamic>{
        'id': groceries.uniqueId,
        'name': 'Food:Groceries',
        'type': 'expense',
        'transactions': 2,
      },
      <String, dynamic>{
        'id': restaurants.uniqueId,
        'name': 'Food:Restaurants',
        'type': 'expense',
        'transactions': 1,
      },
    ]);
  });

  test('list_payees lists matching payees most used first, with their count and total', () async {
    final Map<String, dynamic> all = await runAiTool(tools, 'list_payees', <String, dynamic>{});
    expect(rowsOf(all).first['name'], 'Metro');
    expect(rowsOf(all).first['transactions'], 2);
    expect(rowsOf(all).first['total'], -120.5);

    final Map<String, dynamic> bistro = await runAiTool(tools, 'list_payees', <String, dynamic>{'search': 'bis'});
    expect(rowsOf(bistro).map((Map<String, dynamic> r) => r['name']), <String>['Bistro']);
    expect(rowsOf(bistro).single['total'], -300);
  });

  test('get_transaction returns the status, bank text, number and split lines of a transaction', () async {
    final Transaction cheque = createAiTestTransaction(bank, payee: 'Costco', amount: -100, date: DateTime(2024, 3, 1))
      ..fieldStatus.value = TransactionStatus.cleared
      ..fieldOriginalPayee.value = 'COSTCO WHOLESALE #123'
      ..fieldNumber.value = '1042';
    for (final (double amount, Category category) in <(double, Category)>[(-70, groceries), (-30, restaurants)]) {
      Data().splits.appendNewMoneyObject(
        TransactionSplit(
          id: -1,
          transactionId: cheque.uniqueId,
          categoryId: category.uniqueId,
          payeeId: cheque.fieldPayee.value,
          amount: amount,
          transferId: -1,
          memo: 'part',
          flags: 0,
          budgetBalanceDate: null,
          data: Data(),
        ),
        fireNotification: false,
      );
    }

    final Map<String, dynamic> result = await runAiTool(tools, 'get_transaction', <String, dynamic>{
      'id': cheque.uniqueId,
    });

    expect(result['id'], cheque.uniqueId);
    expect(result['account_id'], bank.uniqueId);
    expect(result['status'], 'cleared');
    expect(result['original_bank_text'], 'COSTCO WHOLESALE #123');
    expect(result['number'], '1042');
    expect(result.containsKey('transfer_transaction_id'), isFalse);
    expect(result['splits'], <Map<String, dynamic>>[
      <String, dynamic>{'amount': -70.0, 'category': 'Food:Groceries', 'payee': 'Costco', 'memo': 'part'},
      <String, dynamic>{'amount': -30.0, 'category': 'Food:Restaurants', 'payee': 'Costco', 'memo': 'part'},
    ]);
  });

  test('get_transaction names the other side of a transfer and leaves out empty details', () async {
    final Transaction out = createAiTestTransaction(bank, payee: '', amount: -500, date: DateTime(2024, 4, 1));
    final Transaction into = createAiTestTransaction(savings, payee: '', amount: 500, date: DateTime(2024, 4, 1));
    Data().convertDisconnectedTransactionsToTransfer(transaction: out, relatedTransaction: into);

    final Map<String, dynamic> result = await runAiTool(tools, 'get_transaction', <String, dynamic>{
      'id': out.uniqueId,
    });

    expect(result['transfer_transaction_id'], out.fieldTransfer.value);
    expect(result.containsKey('original_bank_text'), isFalse);
    expect(result.containsKey('number'), isFalse);
    expect(result.containsKey('splits'), isFalse);
  });

  test('summarize_transactions groups by month in date order, and by payee largest total first', () async {
    final Map<String, dynamic> byMonth = await runAiTool(tools, 'summarize_transactions', <String, dynamic>{
      'group_by': 'month',
      'account_ids': <int>[bank.uniqueId],
    });
    expect(groupsOf(byMonth).map((Map<String, dynamic> g) => g['key']), <String>['2024-01', '2024-02']);
    expect(groupsOf(byMonth).map((Map<String, dynamic> g) => g['total']), <double>[1920, -340.5]);

    final Map<String, dynamic> byPayee = await runAiTool(tools, 'summarize_transactions', <String, dynamic>{
      'group_by': 'payee',
      'account_ids': <int>[bank.uniqueId],
    });
    expect(groupsOf(byPayee).map((Map<String, dynamic> g) => g['key']), <String>['Employer', 'Bistro', 'Metro']);
    expect(groupsOf(byPayee).last['count'], 2);
  });

  test('search_transactions sorted by amount lists the largest amounts first, whatever their sign', () async {
    final Map<String, dynamic> result = await runAiTool(tools, 'search_transactions', <String, dynamic>{
      'account_ids': <int>[bank.uniqueId],
      'sort': 'amount_desc',
    });

    expect(rowsOf(result).map((Map<String, dynamic> r) => r['amount']), <double>[2000, -300, -80, -40.5]);
  });
}
