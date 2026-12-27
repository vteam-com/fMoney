import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_chat_service.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account fidelity;
  late Account activo;
  late Account sixplex;
  late Transaction balanceFix;
  late Transaction wireOut;
  late Transaction wireIn;
  late Transaction deposit;
  late Transaction depositAgain;
  late Transaction dollarsOut;
  late Transaction eurosIn;
  late Transaction cheque;
  final AiFoundTransactions found = AiFoundTransactions();
  late List<AiTool> tools;

  /// Returns a USD account named [name] of [type], open.
  Account openAccount(String name, AccountType type) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

  /// Runs find_bookkeeping_errors with [args].
  Future<Map<String, dynamic>> audit([Map<String, dynamic> args = const <String, dynamic>{}]) =>
      runAiTool(tools, 'find_bookkeeping_errors', args);

  /// Returns the kinds of the findings of [result], in order.
  List<String> kindsOf(Map<String, dynamic> result) =>
      (result['findings'] as List<dynamic>).map((dynamic f) => f['kind'] as String).toList();

  /// Returns the transaction ids of the findings of [result] of [kind].
  List<List<int>> idsOf(Map<String, dynamic> result, String kind) => (result['findings'] as List<dynamic>)
      .where((dynamic f) => f['kind'] == kind)
      .map((dynamic f) => (f['transactions'] as List<dynamic>).map((dynamic t) => t['id'] as int).toList())
      .toList();

  setUp(() {
    resetTestData();
    DataObject.getCurrencyRatio = (String symbol) => symbol == 'EUR' ? 1.18 : 1.0;
    tools = aiAnalysisTools(Data(), found);
    fidelity = openAccount('Fidelity:JPNancy', AccountType.savings);
    activo = openAccount('ActivoBank', AccountType.checking)..fieldCurrency.value = 'EUR';
    sixplex = openAccount('Sixplex', AccountType.asset)..isOpen = false;
    final Account cardA = openAccount('Chase', AccountType.credit);
    final Account cardB = openAccount('Amex', AccountType.credit);
    final Category salary = createTestCategory('Salary', CategoryType.income);
    final Category fix = createTestCategory('???:FixBalance', CategoryType.none);
    final Category streaming = createTestCategory('Streaming');

    // A typical month of 10,000 in income: amounts from 2,500 are worth checking.
    for (int month = 1; month <= 6; month++) {
      createAiTestTransaction(
        fidelity,
        payee: 'Employer',
        amount: 10000,
        date: DateTime(2024, month, 25),
        category: salary,
      );
    }
    createAiTestTransaction(fidelity, payee: 'Opening', amount: 9000000, date: DateTime(2020), category: salary);
    balanceFix = createAiTestTransaction(
      fidelity,
      payee: '',
      amount: -2000000,
      date: DateTime(2024, 12, 30),
      category: fix,
    );
    wireOut = createAiTestTransaction(
      fidelity,
      payee: 'ADJUST WIRE TRANSFER',
      amount: 192778,
      date: DateTime(2025, 7, 10),
    );
    wireIn = createAiTestTransaction(activo, payee: 'From you', amount: 192778, date: DateTime(2025, 7, 11));
    // Entered once as a transfer from the bank, and again from the bank text of the import.
    final Account bofa = openAccount('Bank of America', AccountType.checking)
      ..fieldOpeningBalance.value.setAmount(100000);
    final Transaction sent = createAiTestTransaction(bofa, payee: '', amount: -70224.73, date: DateTime(2024, 10, 9));
    deposit = createAiTestTransaction(fidelity, payee: '', amount: 70224.73, date: DateTime(2024, 10, 9));
    Data().convertDisconnectedTransactionsToTransfer(transaction: sent, relatedTransaction: deposit);
    depositAgain = createAiTestTransaction(
      fidelity,
      payee: 'Electronic Funds Transfer Received',
      amount: 70224.73,
      date: DateTime(2024, 10, 9),
    );
    dollarsOut = createAiTestTransaction(fidelity, payee: 'Wire', amount: -474600, date: DateTime(2025, 12, 5));
    eurosIn = createAiTestTransaction(activo, payee: 'Wire in', amount: 400000, date: DateTime(2025, 12, 9));
    cheque = createAiTestTransaction(activo, payee: 'Cheque', amount: -626000, date: DateTime(2025, 12, 16));
    createAiTestTransaction(sixplex, payee: 'Sale', amount: -19105, date: DateTime(2024, 11, 1));
    // Small look-alikes are not worth reporting: the same subscription on two cards.
    for (final Account card in <Account>[cardA, cardB]) {
      createAiTestTransaction(card, payee: 'Netflix', amount: -15.99, date: DateTime(2025, 3, 3), category: streaming);
    }
    Data().recalculateBalances();
  });

  tearDown(() => DataObject.getCurrencyRatio = Data().currencies.getRatioFromSymbol);

  test(
    'finds the balance fix, the wrong sign, the duplicate and the impossible balances, likely errors first',
    () async {
      final Map<String, dynamic> result = await audit(<String, dynamic>{'limit': 40});
      final List<String> kinds = kindsOf(result);

      expect(kinds.first, 'balance_fix');
      expect(idsOf(result, 'balance_fix'), <List<int>>[
        <int>[balanceFix.uniqueId],
      ]);
      expect(idsOf(result, 'same_direction_pair'), <List<int>>[
        <int>[wireOut.uniqueId, wireIn.uniqueId],
      ]);
      expect(idsOf(result, 'duplicate'), <List<int>>[
        <int>[deposit.uniqueId, depositAgain.uniqueId],
      ]);
      final Map<String, dynamic> negative = (result['findings'] as List<dynamic>).firstWhere(
        (dynamic f) => f['kind'] == 'impossible_negative_balance' && f['account_id'] == activo.uniqueId,
      ) as Map<String, dynamic>;
      expect(negative['balance'], 192778 + 400000 - 626000);
      expect(negative['currency'], 'EUR');
      expect(
        (result['findings'] as List<dynamic>).any(
          (dynamic f) => f['kind'] == 'impossible_negative_balance' && f['account_id'] == sixplex.uniqueId,
        ),
        isTrue,
      );
      // Every likely error comes before the findings only worth a look.
      final List<String> severities = (result['findings'] as List<dynamic>)
          .map((dynamic f) => f['severity'] as String)
          .toList();
      expect(severities.lastIndexOf('likely_error'), lessThan(severities.indexOf('review')));
    },
  );

  test('pairs a transfer between two currencies and lists large amounts with no category, not small ones', () async {
    final Map<String, dynamic> result = await audit(<String, dynamic>{'limit': 40});

    expect(idsOf(result, 'unlinked_currency_transfer'), <List<int>>[
      <int>[dollarsOut.uniqueId, eurosIn.uniqueId],
    ]);
    final List<int> uncategorized = idsOf(
      result,
      'large_uncategorized',
    ).expand((List<int> ids) => ids).toList();
    expect(uncategorized, contains(cheque.uniqueId));
    expect(uncategorized, isNot(contains(eurosIn.uniqueId)));
    // The same subscription on two cards is too small to be a wrong sign.
    expect(idsOf(result, 'same_direction_pair').length, 1);
    expect(found.ids, containsAll(<int>[balanceFix.uniqueId, wireOut.uniqueId, cheque.uniqueId]));
  });

  test('kind narrows the findings and limit caps them, telling the model about the others', () async {
    final Map<String, dynamic> duplicates = await audit(<String, dynamic>{'kind': 'duplicate'});
    expect(kindsOf(duplicates), <String>['duplicate']);
    expect(duplicates.containsKey('statement_gaps'), isFalse);

    final Map<String, dynamic> capped = await audit(<String, dynamic>{'limit': 2});
    expect((capped['findings'] as List<dynamic>).length, 2);
    expect(capped['total_findings'], greaterThan(2));
    expect(capped['note'], contains('call again with kind'));
  });

  test('drops the lowest-ranked findings when long memos would make the result too large', () async {
    final Category fix = createTestCategory('Fix balance');
    for (int i = 1; i <= 40; i++) {
      createAiTestTransaction(
        fidelity,
        payee: '',
        amount: -1000.0 * i,
        date: DateTime(2023, 1, i % 28 + 1),
        category: fix,
        memo: 'x' * 1000,
      );
    }

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'balance_fix', 'limit': 40});

    expect(jsonEncode(result).length, lessThanOrEqualTo(aiMaxToolResultChars));
    expect((result['findings'] as List<dynamic>).length, lessThan(result['total_findings'] as int));
    expect(result['findings'][0]['transactions'][0]['id'], balanceFix.uniqueId);
    expect(result['note'], contains('call again with kind'));
  });

  test('skips pairs a statement confirmed and voided entries, and keeps Assistant groups behind the errors', () async {
    deposit.fieldStatus.value = TransactionStatus.reconciled;
    depositAgain.fieldStatus.value = TransactionStatus.reconciled;
    wireOut.fieldStatus.value = TransactionStatus.voided;

    final Map<String, dynamic> result = await audit(<String, dynamic>{'limit': 40});

    expect(idsOf(result, 'duplicate'), isEmpty);
    expect(idsOf(result, 'same_direction_pair'), isEmpty);
    final List<String> errors = (result['findings'] as List<dynamic>)
        .where((dynamic f) => f['severity'] == 'likely_error')
        .map((dynamic f) => f['kind'] as String)
        .toSet()
        .toList();
    expect(errors, unorderedEquals(<String>['balance_fix', 'impossible_negative_balance']));
    // The untyped ??? category is an Assistant warning, worth a look but not ranked with the errors.
    final Map<String, dynamic> untyped = (result['findings'] as List<dynamic>).firstWhere(
      (dynamic f) => f['kind'] == 'category_without_type',
    ) as Map<String, dynamic>;
    expect(untyped['severity'], 'review');
  });

  test('lists the statement gaps as one row per account', () async {
    final Account old = openAccount('Old checking', AccountType.checking)..isOpen = false;
    for (final int month in <int>[1, 2, 3, 6, 7, 8]) {
      createAiTestTransaction(old, payee: 'Fees', amount: -10, date: DateTime(2013, month, 15));
    }
    Data().recalculateBalances();

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'statement_gap'});
    final Map<String, dynamic> row = (result['statement_gaps']['rows'] as List<dynamic>).firstWhere(
      (dynamic r) => r['account_id'] == old.uniqueId,
    ) as Map<String, dynamic>;

    expect(row['no_transactions_downloaded'], <String>['2013-04-01 to 2013-05-31 (2 statements)']);
    expect(
      (result['statement_gaps']['rows'] as List<dynamic>).where((dynamic r) => r['account_id'] == old.uniqueId),
      hasLength(1),
    );
  });

  test('lists since when a credit card is not paid off, from which transaction', () async {
    final Account card = openAccount('Old card', AccountType.credit)..isOpen = false;
    final Transaction unpaid = createAiTestTransaction(card, payee: 'Shop', amount: -10, date: DateTime(2013, 2, 1));
    createAiTestTransaction(card, payee: 'Shop', amount: -10, date: DateTime(2013, 3, 1));
    Data().accounts.onAllDataLoaded();

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'statement_gap'});
    final Map<String, dynamic> row = (result['statement_gaps']['rows'] as List<dynamic>).firstWhere(
      (dynamic r) => r['account_id'] == card.uniqueId,
    ) as Map<String, dynamic>;

    expect(row['not_paid_off_since'], '2013-02-01');
    expect(row['first_unpaid_transaction_id'], unpaid.uniqueId);
  });

  test('treats a ??? category as no category, not as a balance fix', () async {
    final Transaction sold = createAiTestTransaction(
      fidelity,
      payee: 'Sold Triplex',
      amount: 137765.2,
      date: DateTime(2011, 7, 15),
      category: createTestCategory('???', CategoryType.none),
    );

    final Map<String, dynamic> result = await audit(<String, dynamic>{'limit': 40});

    expect(idsOf(result, 'balance_fix').expand((List<int> ids) => ids), isNot(contains(sold.uniqueId)));
    expect(idsOf(result, 'large_uncategorized').expand((List<int> ids) => ids), contains(sold.uniqueId));
  });

  test('does not take same-amount payments to different people or references for duplicates', () async {
    final Account condo = openAccount('Sixplex sale', AccountType.checking);
    final DateTime day = DateTime(2024, 10, 15);
    createAiTestTransaction(condo, payee: 'Buyer', amount: 900000, date: day);
    createAiTestTransaction(condo, payee: '1/3 Dany', amount: -255719.16, date: day);
    createAiTestTransaction(condo, payee: '1/3 Nancy', amount: -255719.16, date: day);
    createAiTestTransaction(condo, payee: 'PAG.IGCP -160925544965030', amount: -24000, date: day);
    createAiTestTransaction(condo, payee: 'PAG.IGCP -160325544966036', amount: -24000, date: day);
    final Transaction bond = createAiTestTransaction(
      condo,
      payee: '88413QGE2 THIRD FED SVGS',
      amount: -20000,
      date: day,
    );
    final Transaction bondAgain = createAiTestTransaction(
      condo,
      payee: 'THIRD FED SVGS ASSN',
      amount: -20000,
      date: day.add(const Duration(days: 1)),
    );

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'duplicate'});

    expect(idsOf(result, 'duplicate'), <List<int>>[
      <int>[deposit.uniqueId, depositAgain.uniqueId],
      <int>[bond.uniqueId, bondAgain.uniqueId],
    ]);
  });

  test('reports nothing on clean books', () async {
    resetTestData();
    final Account bank = openAccount('Checking', AccountType.checking);
    createAiTestTransaction(
      bank,
      payee: 'Employer',
      amount: 1000,
      date: DateTime.now(),
      category: createTestCategory('Salary', CategoryType.income),
    );
    Data().recalculateBalances();

    final Map<String, dynamic> result = await audit();

    expect(result['total_findings'], 0);
  });

  test('lists payments that were usually transfers, with the accounts they went to', () async {
    resetTestData();
    final Account bank = openAccount('Checking', AccountType.checking);
    final Account card = openAccount('Card', AccountType.credit);
    for (int month = 1; month <= 3; month++) {
      final Transaction bill = createTestTransaction(bank, null, amount: -100, date: DateTime(2023, month, 5))
        ..fieldMemo.value = 'VISA CLASSIC BILL';
      Data().makeTransferLinkage(transactionSource: bill, destinationAccount: card);
    }
    final Transaction missed = createTestTransaction(
      bank,
      'VISA CLASSIC BILL',
      amount: -100,
      date: DateTime(2024, 7, 5),
    );

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'missed_transfer'});
    expect(kindsOf(result), <String>['missed_transfer']);
    final Map<String, dynamic> finding = (result['findings'] as List<dynamic>).single as Map<String, dynamic>;
    expect(finding['accounts'], <String>['Card']);
    expect(idsOf(result, 'missed_transfer'), <List<int>>[
      <int>[missed.uniqueId],
    ]);
    expect(result['what_each_kind_means']['missed_transfer'], contains('make_transfer'));
  });

  test('lists card autopays recorded as spending as likely errors, with their card', () async {
    resetTestData();
    final Account bank = openAccount('Checking', AccountType.checking);
    final Account card = openAccount('Card', AccountType.credit);
    createTestTransaction(card, 'Shop', amount: -111.08, date: DateTime(2019, 7, 30));
    final Transaction autopay = createTestTransaction(bank, 'AUTOPAY', amount: -111.08, date: DateTime(2019, 8, 2));

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'missed_card_payment'});
    final Map<String, dynamic> finding = (result['findings'] as List<dynamic>).single as Map<String, dynamic>;
    expect(finding['severity'], 'likely_error');
    expect(finding['accounts'], <String>['Card']);
    expect(idsOf(result, 'missed_card_payment'), <List<int>>[
      <int>[autopay.uniqueId],
    ]);
  });
}
