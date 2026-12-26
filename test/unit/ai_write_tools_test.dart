import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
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
  late Category condoFees;
  late List<String> summaries;

  /// The write tools, with a dialog the user answers with [apply]; each summary shown lands in [summaries].
  List<AiTool> tools({required bool apply}) =>
      aiWriteTools(Data(), ({required String summary, required List<String> details}) async {
        summaries.add(summary);
        return apply;
      });

  setUp(() {
    resetTestData();
    // Open, as the app makes new accounts
    bank = createTestAccount('Bank')..isOpen = true;
    savings = createTestAccount('Savings')..isOpen = true;
    condoFees = createTestCategory('House:Condo Fees');
    summaries = <String>[];
  });

  group('set_category', () {
    test('changes nothing when the user declines', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'HOA', amount: -488, date: DateTime(2026, 3, 2));

      final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'set_category', <String, dynamic>{
        'transaction_ids': <int>[t.uniqueId],
        'category': 'House:Condo Fees',
      });

      expect(result['applied'], isFalse);
      expect(t.fieldCategoryId.value, -1);
      expect(t.mutation, MutationType.none);
      expect(summaries.single, contains('House:Condo Fees'));
    });

    test('applies as a pending edit, left unsaved, when the user agrees', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'HOA', amount: -488, date: DateTime(2026, 3, 2));
      DataAccess.trackMutations.reset();

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'set_category', <String, dynamic>{
        'transaction_ids': '${t.uniqueId}',
        'category': 'house:condo fees',
      });

      expect(result['applied'], isTrue);
      expect(result['note'], contains('nothing is saved'));
      expect(t.fieldCategoryId.value, condoFees.uniqueId);
      expect(t.mutation, MutationType.changed);
      expect(DataAccess.trackMutations.isMutated(), isTrue);
    });

    test('names similar categories when the category does not exist', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'HOA', amount: -488, date: DateTime(2026, 3, 2));

      expect(
        () => runAiTool(tools(apply: true), 'set_category', <String, dynamic>{
          'transaction_ids': <int>[t.uniqueId],
          'category': 'Condo',
        }),
        throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('House:Condo Fees'))),
      );
      expect(summaries, isEmpty);
    });
  });

  group('link_transfer', () {
    test('refuses two transactions of the same account without asking', () async {
      final Transaction a = createAiTestTransaction(bank, payee: 'x', amount: -10, date: DateTime(2025));
      final Transaction b = createAiTestTransaction(bank, payee: 'x', amount: 10, date: DateTime(2025));

      expect(
        () => runAiTool(tools(apply: true), 'link_transfer', <String, dynamic>{
          'transaction_id': a.uniqueId,
          'other_transaction_id': b.uniqueId,
        }),
        throwsArgumentError,
      );
      expect(summaries, isEmpty);
    });

    test('links opposite amounts in two accounts when the user agrees', () async {
      final Transaction a = createAiTestTransaction(bank, payee: 'x', amount: -10, date: DateTime(2025));
      final Transaction b = createAiTestTransaction(savings, payee: 'x', amount: 10, date: DateTime(2025));

      await runAiTool(tools(apply: true), 'link_transfer', <String, dynamic>{
        'transaction_id': a.uniqueId,
        'other_transaction_id': b.uniqueId,
      });

      expect(a.isTransfer && b.isTransfer, isTrue);
      expect(a.mutation, MutationType.changed);
    });
  });

  group('make_transfer', () {
    test('adds the missing other side in the destination account when the user agrees', () async {
      final Transaction sent = createAiTestTransaction(bank, payee: 'To savings', amount: -30, date: DateTime(2025));
      DataAccess.trackMutations.reset();

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'make_transfer', <String, dynamic>{
        'transaction_ids': <int>[sent.uniqueId],
        'account_id': savings.uniqueId,
      });

      expect(result['changed'], 1);
      expect(sent.isTransfer, isTrue);
      expect(sent.mutation, MutationType.changed);
      final Transaction received = Data().transactions.get(sent.fieldTransfer.value)!;
      expect(received.fieldAccountId.value, savings.uniqueId);
      expect(received.fieldAmount.value.asDouble(), 30);
      expect(received.mutation, MutationType.inserted);
      expect(summaries.single, contains('Savings'));
    });

    test('changes nothing when the user declines', () async {
      final Transaction sent = createAiTestTransaction(bank, payee: 'To savings', amount: -30, date: DateTime(2025));
      final int count = Data().transactions.iterableList().length;

      final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'make_transfer', <String, dynamic>{
        'transaction_ids': <int>[sent.uniqueId],
        'account_id': savings.uniqueId,
      });

      expect(result['applied'], isFalse);
      expect(sent.isTransfer, isFalse);
      expect(Data().transactions.iterableList().length, count);
    });

    test('refuses, without asking, an account in another currency or the same account', () async {
      final Transaction sent = createAiTestTransaction(bank, payee: 'Wire', amount: -30, date: DateTime(2025));
      final Account euros = createTestAccount('Euros')..fieldCurrency.value = 'EUR';

      for (final Account to in <Account>[euros, bank]) {
        expect(
          () => runAiTool(tools(apply: true), 'make_transfer', <String, dynamic>{
            'transaction_ids': <int>[sent.uniqueId],
            'account_id': to.uniqueId,
          }),
          throwsArgumentError,
        );
      }
      expect(summaries, isEmpty);
    });

    /// Expects make_transfer of [t] to [to] to be refused, without asking, with an error containing [reason].
    Future<void> expectRefused(Transaction t, Account to, String reason) async {
      await expectLater(
        () => runAiTool(tools(apply: true), 'make_transfer', <String, dynamic>{
          'transaction_ids': <int>[t.uniqueId],
          'account_id': to.uniqueId,
        }),
        throwsA(
          isA<ArgumentError>().having(
            (ArgumentError e) => e.message,
            'message',
            allOf(contains(reason), contains('Do not guess another account')),
          ),
        ),
      );
      expect(t.isTransfer, isFalse);
      expect(summaries, isEmpty);
    }

    test('refuses an account reconciled on or after the day, whose statements agree without it', () async {
      createAiTestTransaction(
        savings,
        payee: 'Interest',
        amount: 1,
        date: DateTime(2025, 3, 31),
      ).fieldStatus.value = TransactionStatus.reconciled;
      final Transaction before = createAiTestTransaction(bank, payee: 'Wire', amount: -30, date: DateTime(2025, 3));
      final Transaction after = createAiTestTransaction(bank, payee: 'Wire', amount: -40, date: DateTime(2025, 4));

      await expectRefused(before, savings, 'Savings is reconciled through 2025-03-31');

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'make_transfer', <String, dynamic>{
        'transaction_ids': <int>[after.uniqueId],
        'account_id': savings.uniqueId,
      });
      expect(result['changed'], 1);
    });

    test('refuses an account closed at a zero balance', () async {
      final Account closed = createTestAccount('Old bank')..isOpen = false;
      final Transaction payment = createAiTestTransaction(bank, payee: 'Wire', amount: -30, date: DateTime(2025));

      await expectRefused(payment, closed, 'Old bank is closed at a zero balance');
    });

    test('refuses a copy of a payment already transferred with that account', () async {
      final Account card = createTestAccount('Card')..isOpen = true;
      final Transaction paid = createAiTestTransaction(
        bank,
        payee: 'Autopay',
        amount: -2480.84,
        date: DateTime(2017, 2, 15),
      );
      Data().makeTransferLinkage(transactionSource: paid, destinationAccount: card);
      final Transaction statementLine = createAiTestTransaction(
        card,
        payee: 'Payment',
        amount: 2480.84,
        date: DateTime(2017, 2, 23),
      );

      await expectRefused(statementLine, bank, 'the same payment recorded twice');
    });
  });

  group('add_account', () {
    test('adds an open account of the type and currency given, as a pending edit, when the user agrees', () async {
      DataAccess.trackMutations.reset();

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'add_account', <String, dynamic>{
        'name': 'RealEstate:Portugal:Condo',
        'type': 'asset',
        'currency': 'eur',
      });

      final Account account = Data().accounts.get(result['account_id'] as int)!;
      expect(account.fieldName.value, 'RealEstate:Portugal:Condo');
      expect(account.fieldType.value, AccountType.asset);
      expect(account.fieldCurrency.value, 'EUR');
      expect(account.isOpen, isTrue);
      expect(account.mutation, MutationType.inserted);
      expect(summaries.single, contains('RealEstate:Portugal:Condo'));
    });

    test('adds nothing when the user declines, and refuses an unknown type without asking', () async {
      final int count = Data().accounts.iterableList().length;

      await runAiTool(tools(apply: false), 'add_account', <String, dynamic>{
        'name': 'Condo',
        'type': 'asset',
        'currency': 'EUR',
      });
      expect(Data().accounts.iterableList().length, count);

      expect(
        () => runAiTool(tools(apply: true), 'add_account', <String, dynamic>{
          'name': 'Condo',
          'type': 'house',
          'currency': 'EUR',
        }),
        throwsArgumentError,
      );
      expect(summaries, hasLength(1));
    });
  });

  test('merge_payees moves the transactions and removes the emptied payee', () async {
    final Transaction t = createAiTestTransaction(bank, payee: 'AMZN Mktp', amount: -20, date: DateTime(2025));
    final Payee from = Data().payees.getByName('AMZN Mktp')!;
    final Payee to = Data().getOrCreatePayee('Amazon', fireNotification: false);

    final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'merge_payees', <String, dynamic>{
      'from_payee_ids': <int>[from.uniqueId],
      'to_payee_id': to.uniqueId,
    });

    expect(result['changed'], 1);
    expect(t.fieldPayee.value, to.uniqueId);
    expect(from.mutation, MutationType.deleted);
  });

  test('merge_payees also moves deleted transactions, so none points at the removed payee', () async {
    createAiTestTransaction(bank, payee: 'AMZN Mktp', amount: -20, date: DateTime(2025));
    final Transaction deleted = createAiTestTransaction(bank, payee: 'AMZN Mktp', amount: -5, date: DateTime(2025));
    deleted.mutation = MutationType.deleted;
    final Payee from = Data().payees.getByName('AMZN Mktp')!;
    final Payee to = Data().getOrCreatePayee('Amazon', fireNotification: false);

    await runAiTool(tools(apply: true), 'merge_payees', <String, dynamic>{
      'from_payee_ids': <int>[from.uniqueId],
      'to_payee_id': to.uniqueId,
    });

    expect(deleted.fieldPayee.value, to.uniqueId);
    expect(from.mutation, MutationType.deleted);
  });

  group('create_alias', () {
    test('adds the alias and renames the transactions whose bank text it matches', () async {
      final Transaction t = createAiTestTransaction(bank, payee: 'AMZN MKTP CA', amount: -20, date: DateTime(2025));
      final Payee amazon = Data().getOrCreatePayee('Amazon', fireNotification: false);

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'create_alias', <String, dynamic>{
        'pattern': 'amzn mktp ca',
        'payee_id': amazon.uniqueId,
      });

      expect(result['changed'], 1);
      expect(t.fieldPayee.value, amazon.uniqueId);
      expect(Data().aliases.iterableList().map((Alias a) => a.fieldPattern.value), contains('amzn mktp ca'));
      expect(summaries.single, contains('(1)'));
    });

    test('rejects an invalid regular expression without asking', () async {
      final Payee amazon = Data().getOrCreatePayee('Amazon', fireNotification: false);

      expect(
        () => runAiTool(tools(apply: true), 'create_alias', <String, dynamic>{
          'pattern': 'AMZN(',
          'payee_id': amazon.uniqueId,
          'is_regex': true,
        }),
        throwsArgumentError,
      );
      expect(summaries, isEmpty);
    });
  });

  group('events', () {
    late Category house;

    /// Returns an event named [name] from [begin] to [end], unchanged as if loaded from the file.
    Event loadedEvent(String name, DateTime begin, DateTime end) {
      final Event event = Data().events.addNewEvent()
        ..fieldName.value = name
        ..fieldDateBegin.value = begin
        ..fieldDateEnd.value = end
        ..mutation = MutationType.none;
      return event;
    }

    setUp(() => house = createTestCategory('House'));

    test('add_event adds nothing when the user declines', () async {
      final Map<String, dynamic> result = await runAiTool(tools(apply: false), 'add_event', <String, dynamic>{
        'name': 'Home:USA:Kirkland',
        'begin': '2022-05-02',
      });

      expect(result['applied'], isFalse);
      expect(Data().events.iterableList(), isEmpty);
      expect(summaries.single, contains('Home:USA:Kirkland'));
    });

    test('add_event adds the event as a pending insert, left unsaved, when the user agrees', () async {
      DataAccess.trackMutations.reset();

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'add_event', <String, dynamic>{
        'name': 'Home:USA:Kirkland',
        'category': 'house',
        'begin': '2022-05-02',
        'end': '2023-03-31',
      });

      final Event event = Data().events.iterableList().single;
      expect(result['applied'], isTrue);
      expect(result['note'], contains('nothing is saved'));
      expect((result['event'] as Map<String, dynamic>)['id'], event.uniqueId);
      expect(event.fieldName.value, 'Home:USA:Kirkland');
      expect(event.fieldCategoryId.value, house.uniqueId);
      expect(event.fieldDateBegin.value, DateTime(2022, 5, 2));
      expect(event.fieldDateEnd.value, DateTime(2023, 3, 31));
      expect(event.mutation, MutationType.inserted);
      expect(DataAccess.trackMutations.isMutated(), isTrue);
    });

    test('add_event without an end leaves the event ongoing', () async {
      await runAiTool(tools(apply: true), 'add_event', <String, dynamic>{'name': 'Job', 'begin': '2024-01-08'});

      expect(Data().events.iterableList().single.fieldDateEnd.value, isNull);
    });

    test('update_event changes only the fields given, as a pending edit, and shows old and new values', () async {
      final Event madrid = loadedEvent('Home:Spain:Madrid', DateTime(2019, 9), DateTime(2022, 6, 30));

      final Map<String, dynamic> result = await runAiTool(tools(apply: true), 'update_event', <String, dynamic>{
        'id': madrid.uniqueId,
        'end': '2022-05-01',
      });

      expect(result['applied'], isTrue);
      expect(madrid.fieldDateEnd.value, DateTime(2022, 5, 1));
      expect(madrid.fieldDateBegin.value, DateTime(2019, 9));
      expect(madrid.fieldName.value, 'Home:Spain:Madrid');
      expect(madrid.mutation, MutationType.changed);
      expect(summaries.single, contains('Home:Spain:Madrid'));
    });

    test('update_event leaves the event unchanged when the user declines', () async {
      final Event madrid = loadedEvent('Home:Spain:Madrid', DateTime(2019, 9), DateTime(2022, 6, 30));

      await runAiTool(tools(apply: false), 'update_event', <String, dynamic>{
        'id': madrid.uniqueId,
        'end': '2022-05-01',
      });

      expect(madrid.fieldDateEnd.value, DateTime(2022, 6, 30));
      expect(madrid.mutation, MutationType.none);
    });

    test('rejects, without asking, a bad date, an end before the begin, an unknown id or nothing to change', () async {
      final Event madrid = loadedEvent('Home:Spain:Madrid', DateTime(2019, 9), DateTime(2022, 6, 30));

      for (final (String tool, Map<String, dynamic> args) in <(String, Map<String, dynamic>)>[
        ('add_event', <String, dynamic>{'name': 'Trip', 'begin': 'next week'}),
        ('add_event', <String, dynamic>{'name': 'Trip'}),
        ('update_event', <String, dynamic>{'id': madrid.uniqueId, 'end': '2018-01-01'}),
        ('update_event', <String, dynamic>{'id': 999, 'end': '2022-05-01'}),
        ('update_event', <String, dynamic>{'id': madrid.uniqueId}),
      ]) {
        await expectLater(runAiTool(tools(apply: true), tool, args), throwsArgumentError, reason: '$tool $args');
      }
      expect(summaries, isEmpty);
      expect(madrid.mutation, MutationType.none);
    });
  });
}
