import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_write_tools_helper.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  late Account savings;
  late List<String> summaries;
  late List<List<String>> shownDetails;

  /// The write tools, with a dialog the user answers with [apply]; each summary lands in [summaries] and its
  /// detail lines in [shownDetails].
  List<AiTool> tools({required bool apply}) =>
      aiWriteTools(Data(), ({required String summary, required List<String> details}) async {
        summaries.add(summary);
        shownDetails.add(details);
        return apply;
      });

  setUp(() {
    resetTestData();
    bank = createTestAccount('Bank');
    savings = createTestAccount('Savings');
    summaries = <String>[];
    shownDetails = <List<String>>[];
  });

  test('set_category finds the category by its id when given', () async {
    final Category fees = createTestCategory('House:Condo Fees');
    final Transaction t = createAiTestTransaction(bank, payee: 'HOA', amount: -488, date: DateTime(2026, 3, 2));

    final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'set_category', <String, dynamic>{
      'transaction_ids': <int>[t.uniqueId],
      'category_id': fees.uniqueId,
    });

    expect(result['applied'], isTrue);
    expect(t.fieldCategoryId.value, fees.uniqueId);
  });

  test('set_category refuses, without asking, the id of a deleted category', () async {
    final Category fees = createTestCategory('House:Condo Fees')..mutation = MutationType.deleted;
    final Transaction t = createAiTestTransaction(bank, payee: 'HOA', amount: -488, date: DateTime(2026, 3, 2));

    await expectLater(
      runAiTool(tools(apply: true), 'set_category', <String, dynamic>{
        'transaction_ids': <int>[t.uniqueId],
        'category_id': fees.uniqueId,
      }),
      throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('No category'))),
    );
    expect(t.fieldCategoryId.value, -1);
    expect(summaries, isEmpty);
  });

  test('set_category refuses, without asking, an empty list of transactions', () async {
    createTestCategory('House:Condo Fees');

    await expectLater(
      runAiTool(tools(apply: true), 'set_category', <String, dynamic>{
        'transaction_ids': <int>[],
        'category': 'House:Condo Fees',
      }),
      throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('Give between 1'))),
    );
    expect(summaries, isEmpty);
  });

  group('create_alias', () {
    test('refuses, without asking, an empty pattern', () async {
      final Payee amazon = Data().getOrCreatePayee('Amazon', fireNotification: false);

      await expectLater(
        runAiTool(tools(apply: true), 'create_alias', <String, dynamic>{'pattern': '', 'payee_id': amazon.uniqueId}),
        throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('pattern'))),
      );
      expect(summaries, isEmpty);
    });

    test('adds no alias and renames nothing when the user declines', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'AMZN MKTP CA', amount: -20, date: DateTime(2025));
      final int before = t.fieldPayee.value;
      final Payee amazon = Data().getOrCreatePayee('Amazon', fireNotification: false);

      final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'create_alias', <String, dynamic>{
        'pattern': 'amzn mktp ca',
        'payee_id': amazon.uniqueId,
      });

      expect(result['applied'], isFalse);
      expect(result['note'], contains('declined'));
      expect(t.fieldPayee.value, before);
      expect(Data().aliases.iterableList(), isEmpty);
      expect(summaries.single, contains('(1)'));
    });
  });

  test('link_transfer links nothing when the user declines', () async {
    final Transaction a = createAiTestTransaction(bank, payee: 'x', amount: -10, date: DateTime(2025));
    final Transaction b = createAiTestTransaction(savings, payee: 'x', amount: 10, date: DateTime(2025));

    final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'link_transfer', <String, dynamic>{
      'transaction_id': a.uniqueId,
      'other_transaction_id': b.uniqueId,
    });

    expect(result['applied'], isFalse);
    expect(a.isTransfer, isFalse);
    expect(b.isTransfer, isFalse);
    expect(shownDetails.single, hasLength(2));
  });

  group('merge_payees', () {
    test('refuses, without asking, a merge whose only source is the payee kept', () async {
      final Payee amazon = Data().getOrCreatePayee('Amazon', fireNotification: false);

      await expectLater(
        runAiTool(tools(apply: true), 'merge_payees', <String, dynamic>{
          'from_payee_ids': <int>[amazon.uniqueId],
          'to_payee_id': amazon.uniqueId,
        }),
        throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('from_payee_ids'))),
      );
      expect(summaries, isEmpty);
    });

    test('moves nothing when the user declines', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'AMZN Mktp', amount: -20, date: DateTime(2025));
      final Payee from = Data().payees.getByName('AMZN Mktp')!;
      final Payee to = Data().getOrCreatePayee('Amazon', fireNotification: false);

      final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'merge_payees', <String, dynamic>{
        'from_payee_ids': <int>[from.uniqueId],
        'to_payee_id': to.uniqueId,
      });

      expect(result['applied'], isFalse);
      expect(t.fieldPayee.value, from.uniqueId);
      expect(from.mutation, isNot(MutationType.deleted));
      expect(shownDetails.single, <String>['AMZN Mktp']);
    });
  });

  test('update_event changes the category, people and memo, showing each old value before the new one', () async {
    final Category house = createTestCategory('House');
    final Category trip = createTestCategory('Trip');
    final Event event = Data().events.addNewEvent()
      ..fieldName.value = 'Lisbon'
      ..fieldCategoryId.value = house.uniqueId
      ..fieldDateBegin.value = DateTime(2024, 5, 1)
      ..fieldDateEnd.value = DateTime(2024, 5, 10)
      ..fieldPeople.value = 'Ana'
      ..fieldMemo.value = 'old memo'
      ..mutation = MutationType.none;

    final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'update_event', <String, dynamic>{
      'id': event.uniqueId,
      'category_id': trip.uniqueId,
      'people': 'Ana, Rui',
      'memo': 'family trip',
    });

    expect(result['applied'], isTrue);
    expect(event.fieldCategoryId.value, trip.uniqueId);
    expect(event.fieldPeople.value, 'Ana, Rui');
    expect(event.fieldMemo.value, 'family trip');
    expect(event.mutation, MutationType.changed);
    expect(shownDetails.single, hasLength(3));
    expect(shownDetails.single, everyElement(contains(' → ')));
    expect(shownDetails.single.join('\n'), allOf(contains('House → Trip'), contains('Ana → Ana, Rui')));
    expect(shownDetails.single.join('\n'), contains('old memo → family trip'));
    expect((result['event'] as Map<String, dynamic>)['people'], 'Ana, Rui');
  });
}
