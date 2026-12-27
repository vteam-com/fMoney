import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_ui_hook_tools_helper.dart';
import 'package:money/views/panels/list/money_objects_view_selection_helper.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;
  late Account condo;
  late Category utilities;
  late Transaction purchase;
  late Transaction purchaseInAsset;
  late Transaction hydro;
  final List<AiTool> tools = <AiTool>[...aiDataTools(Data()), ...aiAnalysisTools(Data())];

  setUp(() {
    resetTestData();
    // Test accounts start with every flag set, closed included.
    bank = createTestAccount('Canada:CIBC Condo')
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
    condo = createTestAccount('RealEstate:Quebec:Condo')
      ..fieldType.value = AccountType.asset
      ..isOpen = true;
    utilities = createTestCategory('House:Utilities');
    purchase = createAiTestTransaction(bank, payee: '', amount: -235007.5, date: DateTime(2014, 3, 6));
    purchaseInAsset = createAiTestTransaction(condo, payee: '', amount: 235007.5, date: DateTime(2014, 3, 6));
    Data().convertDisconnectedTransactionsToTransfer(transaction: purchase, relatedTransaction: purchaseInAsset);
    hydro = createAiTestTransaction(
      bank,
      payee: 'Hydro Quebec',
      amount: -50,
      date: DateTime(2024, 1, 15),
      category: utilities,
    );
  });

  group('search_transactions', () {
    test('reads an account named as the payee, with no account chosen, as that account', () async {
      final Map<String, dynamic> byName = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'payee': 'realestate:quebec:condo',
      });
      expect((byName['rows'] as List<dynamic>).map((dynamic r) => r['id']), <int>[purchaseInAsset.uniqueId]);
      expect(byName['account_note'], contains('${condo.uniqueId}'));

      final Map<String, dynamic> summary = await runAiTool(tools, 'summarize_transactions', <String, dynamic>{
        'payee': 'RealEstate:Quebec:Condo',
      });
      expect(summary['transactions'], 1);
      expect(summary['account_note'], isNotNull);

      final Map<String, dynamic> transfers = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'payee': 'RealEstate:Quebec:Condo',
        'account_ids': <int>[bank.uniqueId],
      });
      expect((transfers['rows'] as List<dynamic>).map((dynamic r) => r['id']), <int>[purchase.uniqueId]);
      expect(transfers.containsKey('account_note'), isFalse);
    });

    test('finds a transfer by the other account name, in any year, but not by its own account name', () async {
      final Map<String, dynamic> byOther = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'account_ids': <int>[bank.uniqueId],
        'text': 'realestate',
      });
      expect(byOther['total_matches'], 1);
      expect(byOther['rows'][0]['id'], purchase.uniqueId);
      expect(byOther['rows'][0]['transfer_account'], 'RealEstate:Quebec:Condo');

      final Map<String, dynamic> byOwn = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'account_ids': <int>[bank.uniqueId],
        'text': 'cibc',
      });
      expect(byOwn['total_matches'], 0);
    });

    test('filters by date and amount, sorts, caps the rows and reports the total', () async {
      final Map<String, dynamic> recent = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'date_from': '2024-01-01',
      });
      expect((recent['rows'] as List<dynamic>).map((dynamic r) => r['id']), <int>[hydro.uniqueId]);

      final Map<String, dynamic> utilityBills = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'category': 'UTILITIES',
      });
      expect((utilityBills['rows'] as List<dynamic>).map((dynamic r) => r['id']), <int>[hydro.uniqueId]);

      final Map<String, dynamic> large = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'min_amount': '1000',
      });
      expect(large['total_matches'], 2);

      final Map<String, dynamic> oldestOnly = await runAiTool(tools, 'search_transactions', <String, dynamic>{
        'sort': 'date_asc',
        'limit': 1,
      });
      expect(oldestOnly['total_matches'], 3);
      expect((oldestOnly['rows'] as List<dynamic>).length, 1);
      expect(oldestOnly['rows'][0]['date'], '2014-03-06');
      expect(oldestOnly['note'], contains('narrow'));
    });
  });

  test('summarize_transactions totals per year', () async {
    final Map<String, dynamic> summary = await runAiTool(tools, 'summarize_transactions', <String, dynamic>{
      'group_by': 'year',
    });
    expect(summary['groups'], <Map<String, Object>>[
      <String, Object>{'key': '2014', 'count': 2, 'total': 0.0, 'first_date': '2014-03-06', 'last_date': '2014-03-06'},
      <String, Object>{
        'key': '2024',
        'count': 1,
        'total': -50.0,
        'first_date': '2024-01-15',
        'last_date': '2024-01-15',
      },
    ]);
  });

  test('summarize_transactions spans the dates of what is not reconciled yet, per account', () async {
    hydro.fieldStatus.value = TransactionStatus.reconciled;
    createAiTestTransaction(bank, payee: 'Bakery', amount: -12, date: DateTime(2019, 6, 1));

    final Map<String, dynamic> summary = await runAiTool(tools, 'summarize_transactions', <String, dynamic>{
      'group_by': 'account',
      'account_ids': <int>[bank.uniqueId],
      'reconciled': false,
    });

    expect(summary['groups'], <Map<String, Object>>[
      <String, Object>{
        'key': bank.fieldName.value,
        'count': 2,
        'total': -235019.5,
        'first_date': '2014-03-06',
        'last_date': '2019-06-01',
      },
    ]);
  });

  test('search_transactions keeps only reconciled transactions when asked', () async {
    hydro.fieldStatus.value = TransactionStatus.reconciled;

    final Map<String, dynamic> found = await runAiTool(tools, 'search_transactions', <String, dynamic>{
      'reconciled': true,
    });

    expect(found['total_matches'], 1);
  });

  test('find_statement_gaps lists the months an account active every month has no transactions', () async {
    final Map<String, dynamic> none = await runAiTool(tools, 'find_statement_gaps', <String, dynamic>{});
    expect(none['gaps'], isEmpty);
    expect(none['note'], isNotNull);

    final Account old = createTestAccount('Old checking')..isOpen = false;
    final List<Transaction> fees = <Transaction>[
      for (final int month in <int>[1, 2, 3, 6, 7, 8])
        createAiTestTransaction(old, payee: 'Fees', amount: -10, date: DateTime(2013, month, 15)),
    ];
    Data().recalculateBalances();
    final Map<String, dynamic> found = await runAiTool(tools, 'find_statement_gaps', <String, dynamic>{
      'account_ids': <int>[old.uniqueId],
    });

    expect(found['gaps'], <Map<String, Object>>[
      <String, Object>{
        'account': old.fieldName.value,
        'account_id': old.uniqueId,
        'missing': 'no transactions downloaded',
        'from': '2013-04-01',
        'to': '2013-05-31',
        'missing_statements': 2,
        'transaction_id': fees[3].uniqueId,
      },
    ]);
  });

  test('find_statement_gaps tells from when a credit card is not paid off', () async {
    final Account card = createTestAccount('Old card')
      ..fieldType.value = AccountType.credit
      ..isOpen = false;
    final Transaction unpaid = createAiTestTransaction(card, payee: 'Shop', amount: -10, date: DateTime(2013, 2, 1));
    createAiTestTransaction(card, payee: 'Shop', amount: -10, date: DateTime(2013, 3, 1));
    Data().accounts.onAllDataLoaded();

    final Map<String, dynamic> found = await runAiTool(tools, 'find_statement_gaps', <String, dynamic>{
      'account_ids': <int>[card.uniqueId],
    });

    expect(found['gaps'], <Map<String, Object>>[
      <String, Object>{
        'account': 'Old card',
        'account_id': card.uniqueId,
        'missing': 'card balance not paid off',
        'from': '2013-02-01',
        'to': '2013-03-01',
        'missing_statements': 2,
        'transaction_id': unpaid.uniqueId,
      },
    ]);
  });

  test('list_accounts lists closed accounts only when asked', () async {
    createTestAccount('Old savings').isOpen = false;
    final Map<String, dynamic> open = await runAiTool(tools, 'list_accounts', <String, dynamic>{});
    final Map<String, dynamic> all = await runAiTool(tools, 'list_accounts', <String, dynamic>{'include_closed': true});
    expect(open['total_matches'], 2);
    expect(all['total_matches'], 3);
  });

  test('get_transaction explains an unknown id', () async {
    expect(
      () => runAiTool(tools, 'get_transaction', <String, dynamic>{'id': 999}),
      throwsA(isA<ArgumentError>().having((ArgumentError e) => e.message, 'message', contains('search_transactions'))),
    );
  });

  test('find_transfer_matches lists the opposite amount in another account', () async {
    final Account savings = createTestAccount('Savings');
    final Transaction out = createAiTestTransaction(bank, payee: 'Me', amount: -300, date: DateTime(2025, 2, 1));
    final Transaction into = createAiTestTransaction(savings, payee: 'Me', amount: 300, date: DateTime(2025, 2, 2));

    final Map<String, dynamic> result = await runAiTool(tools, 'find_transfer_matches', <String, dynamic>{
      'transaction_id': out.uniqueId,
    });
    expect((result['candidates'] as List<dynamic>).map((dynamic r) => r['id']), <int>[into.uniqueId]);
  });

  test('list_events lists the events, latest first, with their category and dates', () async {
    Data().events.addNewEvent()
      ..fieldName.value = 'Home:Spain:Madrid'
      ..fieldDateBegin.value = DateTime(2019, 9)
      ..fieldDateEnd.value = DateTime(2022, 5, 1);
    Data().events.addNewEvent()
      ..fieldName.value = 'Home:USA:Kirkland'
      ..fieldCategoryId.value = utilities.uniqueId
      ..fieldDateBegin.value = DateTime(2022, 5, 2)
      ..fieldDateEnd.value = null;

    final Map<String, dynamic> result = await runAiTool(tools, 'list_events', <String, dynamic>{'search': 'home'});
    final List<dynamic> rows = result['rows'] as List<dynamic>;

    expect(rows.map((dynamic row) => (row as Map<String, dynamic>)['name']), <String>[
      'Home:USA:Kirkland',
      'Home:Spain:Madrid',
    ]);
    expect(rows.first, containsPair('category', 'House:Utilities'));
    expect(rows.first, containsPair('begin', '2022-05-02'));
    expect(rows.first, isNot(contains('end')));
    expect(rows.last, containsPair('end', '2022-05-01'));
  });

  group('find_event_gaps', () {
    /// Adds an event named [name] from [begin] to [end] (null: ongoing).
    void addEvent(String name, DateTime begin, DateTime? end) {
      Data().events.addNewEvent()
        ..fieldName.value = name
        ..fieldDateBegin.value = begin
        ..fieldDateEnd.value = end;
    }

    /// Returns the findings of find_event_gaps for [args].
    Future<List<Map<String, dynamic>>> findings([Map<String, dynamic> args = const <String, dynamic>{}]) async {
      final Map<String, dynamic> result = await runAiTool(tools, 'find_event_gaps', args);
      return (result['findings'] as List<dynamic>).cast<Map<String, dynamic>>();
    }

    test('finds the days between two events of a group, but not between events that meet', () async {
      addEvent('Home:Spain:Madrid', DateTime(2018), DateTime(2022));
      addEvent('Home:USA:Kirkland', DateTime(2022, 5, 2), DateTime(2023, 3, 31));
      addEvent('Home:Portugal:Porto', DateTime(2023, 4), DateTime(2024, 5));
      addEvent('Job:Acme', DateTime(2015), DateTime(2016));

      final Map<String, dynamic> gap = (await findings()).single;

      expect(gap['kind'], 'gap');
      expect(gap['group'], 'Home');
      expect((gap['first'] as Map<String, dynamic>)['name'], 'Home:Spain:Madrid');
      expect((gap['second'] as Map<String, dynamic>)['name'], 'Home:USA:Kirkland');
      expect(gap['from'], '2022-01-02');
      expect(gap['to'], '2022-05-01');
      expect(gap['days'], 120);
      expect(gap['suggested_fix'], <String, Object>{
        'id': (gap['first'] as Map<String, dynamic>)['id'] as int,
        'end': '2022-05-01',
      });
    });

    test('finds overlaps, also with a long event that covers later ones, and with an ongoing event', () async {
      addEvent('Home:Long', DateTime(2010), DateTime(2020, 12, 31));
      addEvent('Home:Short', DateTime(2012), DateTime(2012, 12, 31));
      addEvent('Home:Next', DateTime(2020, 7), DateTime(2021, 12, 31));
      addEvent('Job:Old', DateTime(2020), null);
      addEvent('Job:New', DateTime(2024), DateTime(2024, 6, 30));

      final List<Map<String, dynamic>> all = await findings();

      expect(all.map((Map<String, dynamic> f) => '${f['kind']} ${f['from']} ${f['to']}'), <String>[
        'overlap 2012-01-01 2012-12-31',
        'overlap 2020-07-01 2020-12-31',
        'overlap 2024-01-01 2024-06-30',
      ]);
      expect((all.last['first'] as Map<String, dynamic>)['end'], 'ongoing');
      // An event inside a longer one leaves the fix to the user; the others end the earlier event the day before.
      expect(all.map((Map<String, dynamic> f) => (f['suggested_fix'] as Map<String, dynamic>?)?['end']), <String?>[
        null,
        '2020-06-30',
        '2023-12-31',
      ]);
    });

    test('leaves the fix to the user when two events begin the same day', () async {
      addEvent('Home:A', DateTime(2020), DateTime(2020, 12, 31));
      addEvent('Home:B', DateTime(2020), DateTime(2021, 12, 31));

      final Map<String, dynamic> overlap = (await findings()).single;

      expect(overlap['kind'], 'overlap');
      expect(overlap.containsKey('suggested_fix'), isFalse);
    });

    test('checks only the events named in search, and says when they all meet', () async {
      addEvent('Home:Spain:Madrid', DateTime(2018), DateTime(2022));
      addEvent('Home:USA:Kirkland', DateTime(2022, 1, 2), DateTime(2023, 3, 31));
      addEvent('Job:Acme', DateTime(2015), DateTime(2016));
      addEvent('Job:Beta', DateTime(2018), DateTime(2019));

      final Map<String, dynamic> result = await runAiTool(tools, 'find_event_gaps', <String, dynamic>{
        'search': 'home',
      });

      expect(result['groups_checked'], <String>['Home']);
      expect(result['findings'], isEmpty);
      expect(result['note'], contains('meet'));
    });
  });

  group('UI hooks', () {
    test('show_transactions adds a button filtered by account, category and dates', () async {
      final List<AiChatAction> actions = <AiChatAction>[];
      await runAiTool(aiUiHookTools(Data(), actions), 'show_transactions', <String, dynamic>{
        'label': 'Utilities',
        'account_ids': <int>[bank.uniqueId],
        'category': 'utilities',
        'date_from': '2024-01-01',
        'text': 'hydro',
      });

      final AiChatAction action = actions.single;
      expect(action.viewId, ViewId.viewTransactions);
      expect(action.textFilter, 'hydro');
      final Map<String, FieldFilter> filters = <String, FieldFilter>{
        for (final FieldFilter filter in action.columnFilters.list) filter.fieldName: filter,
      };
      expect(filters[columnIdAccount]!.strings, <String>['Canada:CIBC Condo']);
      expect(filters[columnIdCategory]!.strings, <String>['House:Utilities']);
      expect(filters[columnIdDate]!.byDateRange, isTrue);
      expect(filters[columnIdDate]!.strings.first, '2024-01-01');
    });

    test('show_transactions shows exactly the given transactions, and refuses a button that shows nothing', () async {
      final List<AiChatAction> actions = <AiChatAction>[];
      final List<AiTool> hooks = aiUiHookTools(Data(), actions);
      await runAiTool(hooks, 'show_transactions', <String, dynamic>{
        'label': 'Candidates',
        'transaction_ids': <int>[hydro.uniqueId, purchase.uniqueId],
        'text': 'Condo Quebec rental',
      });

      final AiChatAction action = actions.single;
      expect(action.textFilter, isEmpty);
      // Filtered as the Transactions view does: table columns for text, every field for column filters.
      final List<Transaction> shown = Data().transactions
          .iterableList()
          .where(
            (Transaction t) => isMoneyObjectMatchingFilters(
              areFiltersOn: true,
              fieldToDisplay: Transaction.fieldsForColumnView as Fields<DataObject>,
              fieldsForColumnFilters: Transaction.fields as Fields<DataObject>,
              instance: t,
              filterByText: '',
              filterByFieldsValue: action.columnFilters,
            ),
          )
          .toList();
      expect(shown, unorderedEquals(<Transaction>[hydro, purchase]));
      // The hidden Id column has no header glyph: the clear filters tooltip names the filter.
      expect(describeActiveFilters('', action.columnFilters), 'Id: ${hydro.uniqueId}, ${purchase.uniqueId}');
      final FieldFilters many = FieldFilters(<FieldFilter>[
        FieldFilter(fieldName: 'Id', strings: <String>[for (int id = 1; id <= 12; id++) '$id']),
        FieldFilter(fieldName: 'Date', strings: <String>['2024-01-01', '2024-12-31'], byDateRange: true),
      ]);
      expect(
        describeActiveFilters('rent', many),
        '"rent"\nId: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, +2\nDate: 2024-01-01 - 2024-12-31',
      );

      expect(
        () => runAiTool(hooks, 'show_transactions', <String, dynamic>{'label': 'x', 'text': 'Condo Quebec rental'}),
        throwsArgumentError,
      );
      expect(
        () => runAiTool(hooks, 'show_transactions', <String, dynamic>{
          'label': 'x',
          'transaction_ids': <int>[987654],
        }),
        throwsArgumentError,
      );
      expect(actions, hasLength(1));
    });

    test('show_transactions with last_found shows what the last search found, even in an earlier answer', () async {
      final AiFoundTransactions found = AiFoundTransactions();
      final List<AiChatAction> actions = <AiChatAction>[];
      final List<AiTool> hooks = aiUiHookTools(Data(), actions, found);
      expect(
        () => runAiTool(hooks, 'show_transactions', <String, dynamic>{'label': 'x', 'last_found': true}),
        throwsArgumentError,
      );

      await runAiTool(aiDataTools(Data(), found), 'search_transactions', <String, dynamic>{
        'text': 'hydro',
        'limit': 1,
      });
      await runAiTool(hooks, 'show_transactions', <String, dynamic>{'label': 'Found', 'last_found': true});

      expect(found.ids, <int>[hydro.uniqueId]);
      expect(actions.single.columnFilters.list.single.strings, <String>['${hydro.uniqueId}']);
    });

    test('open_view adds a button for a known view and rejects others', () async {
      final List<AiChatAction> actions = <AiChatAction>[];
      final List<AiTool> hooks = aiUiHookTools(Data(), actions);
      await runAiTool(hooks, 'open_view', <String, dynamic>{'label': 'Payees', 'view': 'payees', 'select_id': 4});
      expect(actions.single.viewId, ViewId.viewPayees);
      expect(actions.single.selectedId, 4);
      expect(
        () => runAiTool(hooks, 'open_view', <String, dynamic>{'label': 'x', 'view': 'nowhere'}),
        throwsArgumentError,
      );
    });

    test('a button survives the saved chat history', () {
      final AiChatAction action = AiChatAction(
        label: 'Condo',
        viewId: ViewId.viewAccounts,
        selectedId: 3,
        textFilter: 'x',
      );
      final AiChatAction restored = AiChatAction.fromJson(action.toJson());
      expect(restored.toJson(), action.toJson());
    });
  });
}
