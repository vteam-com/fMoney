import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_related_transactions_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String toolName = 'find_related_transactions';
  final AiFoundTransactions found = AiFoundTransactions();
  final List<AiTool> tools = <AiTool>[aiRelatedTransactionsTool(Data(), found)];
  late Category income;
  late Category fees;
  late Account mixed;
  late Account other;
  late Transaction missedByWords;
  late Transaction missedByPayee;
  late Transaction missedByAmount;
  late Transaction missedByKeyword;
  late Transaction missedElsewhere;

  /// Returns the ids of the candidates in [result], best first.
  List<int> candidateIds(Map<String, dynamic> result) =>
      (result['candidates'] as List<dynamic>).map((dynamic c) => c['id'] as int).toList();

  setUp(() {
    resetTestData();
    income = createTestCategory('Project:Income', CategoryType.income);
    fees = createTestCategory('Project:Fees');
    final Category groceries = createTestCategory('Food:Groceries');
    // Test accounts start with every flag set, closed included.
    mixed = createTestAccount('Mixed Bank')
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
    other = createTestAccount('Old Checking')..fieldType.value = AccountType.checking;

    // The group: what is categorized for the project.
    for (int month = 1; month <= 3; month++) {
      createAiTestTransaction(mixed, payee: 'Client', amount: 1500, date: DateTime(2015, month), category: income);
    }
    createAiTestTransaction(
      mixed,
      payee: 'Ville',
      amount: -900,
      date: DateTime(2015, 7),
      category: fees,
      memo: 'sherbrooke duplex permit',
    );
    createAiTestTransaction(
      mixed,
      payee: 'Supplies',
      amount: -40,
      date: DateTime(2015, 8),
      category: fees,
      memo: 'sherbrooke duplex',
    );

    // Missed, in the mixed account.
    missedByWords = createAiTestTransaction(
      mixed,
      payee: 'Plumber',
      amount: -220,
      date: DateTime(2015, 4, 10),
      category: groceries,
      memo: 'sherbrooke duplex leak',
    );
    missedByPayee = createAiTestTransaction(mixed, payee: 'Ville', amount: -910, date: DateTime(2015, 5, 10));
    missedByAmount = createAiTestTransaction(mixed, payee: 'Deposit', amount: 1500, date: DateTime(2015, 6, 10));
    missedByKeyword = createAiTestTransaction(
      mixed,
      payee: 'Cash',
      amount: -30,
      date: DateTime(2015, 8, 2),
      memo: 'paint',
    );

    // Missed in another, closed account; unrelated; or outside the group's dates.
    missedElsewhere = createAiTestTransaction(other, payee: 'Ville', amount: -905, date: DateTime(2015, 6, 1));
    // The group's recurring 1500 in another currency: a different amount, not a candidate.
    final Account euros = createTestAccount('Euro Bank')
      ..fieldType.value = AccountType.checking
      ..fieldCurrency.value = 'EUR'
      ..isOpen = true;
    createAiTestTransaction(euros, payee: 'Shop', amount: 1500, date: DateTime(2015, 6, 12));
    createAiTestTransaction(mixed, payee: 'Grocer', amount: -80, date: DateTime(2015, 5), category: groceries);
    createAiTestTransaction(other, payee: 'Sherbrooke Inn', amount: -60, date: DateTime(2030, 1));
    for (int day = 1; day <= 21; day++) {
      createAiTestTransaction(other, payee: 'Coffee Ville', amount: -3, date: DateTime(2030, 2, day));
    }
  });

  tearDown(() => Data().clearExistingData());

  test('learns the group words, payees and recurring amounts, and ranks the missed transactions', () async {
    final Map<String, dynamic> result = await runAiTool(tools, toolName, <String, dynamic>{'category': 'project'});

    // Equal scores: newest first.
    expect(candidateIds(result), <int>[
      missedByWords.uniqueId,
      missedByAmount.uniqueId,
      missedElsewhere.uniqueId,
      missedByPayee.uniqueId,
    ]);
    final List<dynamic> candidates = result['candidates'] as List<dynamic>;
    expect(candidates[0]['reasons'], containsAll(<String>['mentions "sherbrooke"', 'mentions "duplex"']));
    expect(candidates[1]['reasons'], contains('same amount as 3 group transactions'));
    expect(candidates[3]['reasons'], contains('payee "Ville": 1 of its 3 transactions are in the group'));
    expect(result['candidates_by_account'], <String, int>{'Mixed Bank': 3, 'Old Checking (closed)': 1});
    expect(result['words'], unorderedEquals(<String>['sherbrooke', 'duplex']));
    expect(found.ids, candidateIds(result));
    expect(
      result['summary'],
      startsWith('The group has 5 categorized transactions. 4 other transactions from 2014-12-01'),
    );
  });

  test(
    'looks only in the accounts and uncategorized rows asked for, and ignores keywords that are too common',
    () async {
      final Map<String, dynamic> result = await runAiTool(tools, toolName, <String, dynamic>{
        'category': 'project',
        'account_ids': <int>[mixed.uniqueId],
        'uncategorized': true,
        'keywords': 'paint, ville',
      });

      expect(candidateIds(result), <int>[missedByKeyword.uniqueId, missedByAmount.uniqueId, missedByPayee.uniqueId]);
      expect(result['ignored_keywords'], 'ville: too common to point to the group');
    },
  );

  test('a rental building name designates its categories', () async {
    Data().rentBuildings.appendMoneyObject(
      RentBuilding.fromJson(<String, dynamic>{
        'Id': 1,
        'Name': 'Duplex Sherbrooke',
        'CategoryForIncome': income.uniqueId,
        'CategoryForTaxes': fees.uniqueId,
      }, Data()),
    );
    Data().rentBuildings.onAllDataLoaded();

    expect(aiCategoryIdsNamed('my rental sherbrooke duplex', Data()), <int>[income.uniqueId, fees.uniqueId]);
    expect(aiCategoryIdsNamed('fees', Data()), <int>[fees.uniqueId]);
    expect(aiCategoryIdsNamed('duplex', Data()), isEmpty);
  });

  test('asks for a description of the group, and says when nothing is categorized for it', () async {
    expect(
      () => runAiTool(tools, toolName, <String, dynamic>{
        'account_ids': <int>[mixed.uniqueId],
      }),
      throwsA(isA<ArgumentError>()),
    );
    final Map<String, dynamic> none = await runAiTool(tools, toolName, <String, dynamic>{'category': 'castle'});
    expect(none['note'], contains('Nothing is categorized'));
  });
}
