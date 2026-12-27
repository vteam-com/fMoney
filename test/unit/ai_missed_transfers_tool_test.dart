import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_write_tools_helper.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String toolName = 'find_missed_transfers';
  const String payer = 'INSURER.SEC.FIN.';
  List<String> confirmed = <String>[];
  final AiFoundTransactions found = AiFoundTransactions();
  final List<AiTool> tools = <AiTool>[
    ...aiAnalysisTools(Data(), found),
    ...aiWriteTools(Data(), ({required String summary, required List<String> details}) async {
      confirmed = details;
      return true;
    }),
  ];
  late Account checking;
  late Account policy;
  late Category insurance;

  /// Creates an open account named [name] of [type].
  Account openAccount(String name, AccountType type) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

  /// Runs the tool for the policy account, on [amount] when given.
  Future<Map<String, dynamic>> findMissed([double? amount]) => runAiTool(tools, toolName, <String, dynamic>{
    'account_id': policy.uniqueId,
    'amount': ?amount,
  });

  /// Returns the ids listed in [result].
  List<int> idsOf(Map<String, dynamic> result) =>
      (result['rows'] as List<dynamic>).map((dynamic row) => row['id'] as int).toList();

  setUp(() {
    resetTestData();
    checking = openAccount('Checking', AccountType.checking);
    policy = openAccount('Policy', AccountType.asset);
    insurance = createTestCategory('Insurance');
    final Category savings = createTestCategory('Savings');
    // Linked transfers: their payee is cleared, only the memo still names it.
    for (int month = 1; month <= 3; month++) {
      Data().makeTransferLinkage(
        transactionSource: createAiTestTransaction(
          checking,
          payee: payer,
          amount: -25,
          date: DateTime(2024, month, 15),
          memo: payer,
          category: savings,
        ),
        destinationAccount: policy,
      );
    }
  });

  tearDown(() => Data().clearExistingData());

  test('finds the categorized payments never linked, oldest first, which make_transfer then links', () async {
    final Transaction may = createAiTestTransaction(
      checking,
      payee: payer,
      amount: -25,
      date: DateTime(2024, 5, 15),
      category: insurance,
      memo: 'PREAUTHORIZED DEBIT',
    );
    final Transaction april = createAiTestTransaction(
      checking,
      payee: payer,
      amount: -25,
      date: DateTime(2024, 4, 15),
      category: insurance,
    );

    final Map<String, dynamic> result = await findMissed(25);
    expect(idsOf(result), <int>[april.uniqueId, may.uniqueId]);
    expect(result['next_step'], contains('make_transfer'));
    expect(found.ids, idsOf(result));

    await runAiTool(tools, 'make_transfer', <String, dynamic>{
      'transaction_ids': idsOf(result),
      'account_id': result['account_id'],
    });
    expect(confirmed, everyElement(endsWith('Insurance → Savings')));
    expect(april.categoryName, 'Savings');
    expect(april.relatedAccount, policy);
    expect(may.relatedAccount, policy);

    final Map<String, dynamic> after = await findMissed(25);
    expect(after['rows'], isEmpty);
    expect(after['next_step'], contains('search_transactions'));
  });

  test('the Assistant leaves out a voided payment, as the tool does', () async {
    final Transaction payment = createAiTestTransaction(
      checking,
      payee: payer,
      amount: -25,
      date: DateTime(2024, 4, 15),
    );
    expect(findBookkeepingSuggestions(Data()).single.transactions, <Transaction>[payment]);
    expect(idsOf(await findMissed()), <int>[payment.uniqueId]);

    payment.fieldStatus.value = TransactionStatus.voided;
    expect(findBookkeepingSuggestions(Data()), isEmpty);
    expect(idsOf(await findMissed()), isEmpty);
  });

  test('a voided transfer of the same amount does not stop make_transfer from linking what the tool found', () async {
    final Transaction voided = createAiTestTransaction(
      checking,
      payee: payer,
      amount: -25,
      date: DateTime(2024, 6, 14),
    );
    moveTransactionsToAccount(<Transaction>[voided], policy, Data());
    voided.fieldStatus.value = TransactionStatus.voided;
    final Transaction payment = createAiTestTransaction(
      checking,
      payee: payer,
      amount: -25,
      date: DateTime(2024, 6, 15),
    );

    expect(idsOf(await findMissed()), <int>[payment.uniqueId]);
    await runAiTool(tools, 'make_transfer', <String, dynamic>{
      'transaction_ids': <int>[payment.uniqueId],
      'account_id': policy.uniqueId,
    });
    expect(payment.relatedAccount, policy);
  });

  test('leaves out what does not repeat the earlier transfers', () async {
    final Account other = openAccount('Other', AccountType.checking);
    final DateTime date = DateTime(2024, 4, 15);
    // Another payee, another amount, another account, the opposite direction, a copy of a linked one, a voided one.
    createAiTestTransaction(checking, payee: 'Shop', amount: -25, date: date);
    createAiTestTransaction(checking, payee: payer, amount: -505, date: date);
    createAiTestTransaction(other, payee: payer, amount: -25, date: date);
    createAiTestTransaction(checking, payee: payer, amount: 25, date: date);
    createAiTestTransaction(checking, payee: payer, amount: -25, date: DateTime(2024, 3, 16));
    createAiTestTransaction(checking, payee: payer, amount: -25, date: date).fieldStatus.value =
        TransactionStatus.voided;
    final Transaction missed = createAiTestTransaction(checking, payee: payer, amount: -25, date: date);

    expect(idsOf(await findMissed()), <int>[missed.uniqueId]);
    expect(idsOf(await findMissed(40)), isEmpty);
  });

  test('leaves out payments dated before the account was reconciled', () async {
    createAiTestTransaction(checking, payee: payer, amount: -25, date: DateTime(2024, 4, 15));
    createAiTestTransaction(policy, payee: 'Interest', amount: 5, date: DateTime(2024, 12, 31)).fieldStatus.value =
        TransactionStatus.reconciled;

    expect(idsOf(await findMissed()), isEmpty);
  });
}
