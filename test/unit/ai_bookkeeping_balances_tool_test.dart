import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<AiTool> tools = aiAnalysisTools(Data());

  /// Returns an open USD account named [name] of [type].
  Account openAccount(String name, AccountType type) => createTestAccount(name)
    ..fieldType.value = type
    ..isOpen = true;

  /// Runs find_bookkeeping_errors with [args].
  Future<Map<String, dynamic>> audit(Map<String, dynamic> args) => runAiTool(tools, 'find_bookkeeping_errors', args);

  /// Returns the findings of [result].
  List<Map<String, dynamic>> findingsOf(Map<String, dynamic> result) =>
      (result['findings'] as List<dynamic>).cast<Map<String, dynamic>>();

  setUp(resetTestData);

  test('reports a closed account still holding money, worth a look rather than an error', () async {
    final Account old = openAccount('Old checking', AccountType.checking)..isOpen = false;
    createAiTestTransaction(old, payee: 'Interest', amount: 42.5, date: DateTime(2020, 3, 1));
    Data().recalculateBalances();

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'closed_account_balance'});

    expect(findingsOf(result), <Map<String, dynamic>>[
      <String, dynamic>{
        'kind': 'closed_account_balance',
        'severity': 'review',
        'impact': 42.5,
        'account': 'Old checking',
        'account_id': old.uniqueId,
        'account_type': 'checking',
        'balance': 42.5,
        'currency': 'USD',
      },
    ]);
    expect(result['what_each_kind_means'], <String, dynamic>{
      'closed_account_balance': 'A closed account whose balance is not zero: an entry is missing or wrong.',
    });
  });

  test('names the usual category of an uncategorized transaction whose payee usually has one', () async {
    final Account bank = openAccount('Bank', AccountType.checking);
    final Category phone = createTestCategory('Bills:Phone');
    createAiTestTransaction(bank, payee: 'Bell', amount: -60, date: DateTime(2024, 1, 10), category: phone);
    final Transaction missing = createAiTestTransaction(bank, payee: 'Bell', amount: -60, date: DateTime(2024, 2, 10));
    createAiTestTransaction(
      bank,
      payee: 'Employer',
      amount: 1000,
      date: DateTime(2024, 1, 25),
      category: createTestCategory('Salary', CategoryType.income),
    );
    Data().updateAll();

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'uncategorized_known_payee'});

    final Map<String, dynamic> finding = findingsOf(result).single;
    expect(finding['subject'], 'Bills:Phone');
    expect(finding['usual_category'], 'Bills:Phone');
    expect((finding['transactions'] as List<dynamic>).map((dynamic t) => t['id']), <int>[missing.uniqueId]);
  });

  test('lists the accounts missing statements, the one with the most recent gap first', () async {
    final Account older = openAccount('Older checking', AccountType.checking)..isOpen = false;
    final Account newer = openAccount('Newer checking', AccountType.checking)..isOpen = false;
    for (final int month in <int>[1, 2, 3, 6, 7, 8]) {
      createAiTestTransaction(older, payee: 'Fees', amount: -10, date: DateTime(2013, month, 15));
      createAiTestTransaction(newer, payee: 'Fees', amount: -10, date: DateTime(2016, month, 15));
    }
    Data().recalculateBalances();

    final Map<String, dynamic> result = await audit(<String, dynamic>{'kind': 'statement_gap'});

    final List<Map<String, dynamic>> rows = (result['statement_gaps']['rows'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .where((Map<String, dynamic> row) => row.containsKey('no_transactions_downloaded'))
        .toList();
    expect(rows.map((Map<String, dynamic> row) => row['account_id']), <int>[newer.uniqueId, older.uniqueId]);
    expect(rows.first['no_transactions_downloaded'], <String>['2016-04-01 to 2016-05-31 (2 statements)']);
    expect(rows.last['no_transactions_downloaded'], <String>['2013-04-01 to 2013-05-31 (2 statements)']);
  });
}
