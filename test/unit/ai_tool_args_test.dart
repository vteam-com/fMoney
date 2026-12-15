import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('limitArg keeps the limit between 1 and the maximum, and defaults when missing or not a number', () {
    expect(<String, dynamic>{}.limitArg('limit', byDefault: 15, max: 40), 15);
    expect(<String, dynamic>{'limit': 'many'}.limitArg('limit', byDefault: 15, max: 40), 15);
    expect(<String, dynamic>{'limit': '25'}.limitArg('limit', byDefault: 15, max: 40), 25);
    expect(<String, dynamic>{'limit': 0}.limitArg('limit', byDefault: 15, max: 40), 1);
    expect(<String, dynamic>{'limit': 900}.limitArg('limit', byDefault: 15, max: 40), 40);
  });

  group('transaction helpers', () {
    late Account bank;

    setUp(() {
      resetTestData();
      bank = createTestAccount('Bank');
    });

    test('aiIsLive keeps dated transactions, but not deleted, undated or voided ones', () {
      Transaction make() => createAiTestTransaction(bank, payee: 'x', amount: -1, date: DateTime(2025));

      expect(aiIsLive(make()), isTrue);
      expect(aiIsLive(make()..mutation = MutationType.deleted), isFalse);
      expect(aiIsLive(make()..fieldDateTime.value = null), isFalse);
      expect(aiIsLive(make()..fieldStatus.value = TransactionStatus.voided), isFalse);
    });

    test('aiCentsOf returns the signed amount in whole cents', () {
      expect(aiCentsOf(createAiTestTransaction(bank, payee: 'x', amount: -12.34, date: DateTime(2025))), -1234);
      expect(aiCentsOf(createAiTestTransaction(bank, payee: 'x', amount: 0.1, date: DateTime(2025))), 10);
    });
  });
}
