// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Rows returned when the model does not ask for a number.
const int _defaultRowLimit = 50;

/// Most rows a tool returns, so one result cannot flood the model's context.
const int _maxRowLimit = 200;

/// Most groups a summary returns.
const int _maxGroups = 100;

/// Most names a category or payee listing returns.
const int _maxNamedItems = 200;

/// Cents per currency unit, to round totals to cents.
const int _centsPerUnit = 100;

/// Characters of a YYYY-MM month key.
const int _monthKeyLength = 7;

/// Argument: how many rows to return.
const String _argLimit = 'limit';

/// Argument: row order.
const String _argSort = 'sort';

/// Argument: how to group a summary.
const String _argGroupBy = 'group_by';

/// Argument: part of a name to find.
const String _argSearch = 'search';

/// Argument: also list closed accounts.
const String _argIncludeClosed = 'include_closed';

/// Argument: one transaction id.
const String _argId = 'id';

/// Sort: newest first.
const String _sortDateDesc = 'date_desc';

/// Sort: oldest first.
const String _sortDateAsc = 'date_asc';

/// Sort: largest amount (without sign) first.
const String _sortAmountDesc = 'amount_desc';

/// Group by month.
const String _groupMonth = 'month';

/// Group by year.
const String _groupYear = 'year';

/// Group by category.
const String _groupCategory = 'category';

/// Group by payee or transfer account.
const String _groupPayee = 'payee';

/// Group by account.
const String _groupAccount = 'account';

/// Returns the read-only tools that look up accounts, transactions, categories and payees; search_transactions
/// remembers its matches in [found]. They read [data].
List<AiTool> aiDataTools(Data data, [AiFoundTransactions? found]) => <AiTool>[
  AiTool(
    name: 'list_accounts',
    description:
        'Lists accounts with id, name, type, balance, currency, number of transactions and date range. '
        'Call it first to turn account names into the ids other tools take.',
    parameters: <String, Map<String, Object>>{
      _argSearch: aiStringParam('Part of the account name to find; omit to list all.'),
      _argIncludeClosed: aiBoolParam('true to also list closed accounts.'),
    },
    run: (Map<String, dynamic> args) async => _listAccounts(args, data),
  ),
  AiTool(
    name: 'search_transactions',
    description:
        'Searches all transactions in every year (not only recent ones) and returns matching rows '
        'with the total number of matches. Combine filters to narrow the search.',
    parameters: <String, Map<String, Object>>{
      ...AiTransactionQuery.parameters,
      _argSort: aiStringParam(
        'Row order, newest first by default.',
        values: <String>[_sortDateDesc, _sortDateAsc, _sortAmountDesc],
      ),
      _argLimit: aiIntParam('Most rows to return, $_defaultRowLimit by default, at most $_maxRowLimit.'),
    },
    run: (Map<String, dynamic> args) async => _searchTransactions(args, data, found),
  ),
  AiTool(
    name: 'summarize_transactions',
    description:
        'Totals and counts the matching transactions per month, year, category, payee or account, with the first '
        'and last date of each group, without listing them. Use it for "how much" and "since when" questions; '
        'split transactions count per split line.',
    parameters: <String, Map<String, Object>>{
      ...AiTransactionQuery.parameters,
      _argGroupBy: aiStringParam(
        'How to group the totals.',
        values: <String>[_groupMonth, _groupYear, _groupCategory, _groupPayee, _groupAccount],
      ),
    },
    required: <String>[_argGroupBy],
    run: (Map<String, dynamic> args) async => _summarizeTransactions(args, data),
  ),
  AiTool(
    name: 'get_transaction',
    description:
        'Returns every detail of one transaction: status, original bank text, number, split lines and transfer.',
    parameters: <String, Map<String, Object>>{_argId: aiIntParam('Transaction id.')},
    required: <String>[_argId],
    run: (Map<String, dynamic> args) async => _getTransaction(args, data),
  ),
  AiTool(
    name: 'list_categories',
    description: 'Lists categories with id, full name (Parent:Child), type and number of transactions.',
    parameters: <String, Map<String, Object>>{_argSearch: aiStringParam('Part of the category name to find.')},
    run: (Map<String, dynamic> args) async => _listCategories(args, data),
  ),
  AiTool(
    name: 'list_payees',
    description: 'Lists payees with id, name, number of transactions and total amount, most used first.',
    parameters: <String, Map<String, Object>>{_argSearch: aiStringParam('Part of the payee name to find.')},
    run: (Map<String, dynamic> args) async => _listPayees(args, data),
  ),
  AiTool(
    name: 'list_events',
    description:
        'Lists life events (a home, a job, a trip...) with id, name, category, begin and end dates, people '
        'and memo, latest first. An event with no end date is ongoing.',
    parameters: <String, Map<String, Object>>{_argSearch: aiStringParam('Part of the event name to find.')},
    run: (Map<String, dynamic> args) async => _listEvents(args, data),
  ),
];

/// Returns [value] rounded to cents.
double aiRoundToCents(double value) => (value * _centsPerUnit).round() / _centsPerUnit;

/// Returns the live item of [collection] with [id], or throws telling the model to find ids with [listTool].
T aiItemById<T extends DataObject>(int? id, MoneyObjects<T> collection, String listTool) {
  final T? item = id == null ? null : collection.get(id);
  if (item == null || item.isDeleted) {
    throw ArgumentError('Nothing has the id $id; use $listTool to find ids.');
  }
  return item;
}

/// Returns the transaction of [data] whose id is the argument [key] of [args], or throws a message the model can act
/// on.
Transaction aiTransactionFromArgs(Map<String, dynamic> args, String key, Data data) =>
    aiItemById(args.intArg(key), data.transactions, 'search_transactions');

/// Returns the payee of [data] whose id is the argument [key] of [args], or throws a message the model can act on.
Payee aiPayeeFromArgs(Map<String, dynamic> args, String key, Data data) =>
    aiItemById(args.intArg(key), data.payees, 'list_payees');

/// Returns [payee] as a row for a tool result.
Map<String, Object> aiPayeeRow(Payee payee) => <String, Object>{
  'id': payee.uniqueId,
  'name': payee.fieldName.value,
  'transactions': payee.fieldCount.value,
  'total': aiRoundToCents(payee.fieldSum.value.asDouble()),
};

/// Returns [event] as a row for a tool result, leaving out empty values.
Map<String, Object> aiEventRow(Event event) => <String, Object>{
  'id': event.uniqueId,
  'name': event.fieldName.value,
  if (event.fieldCategoryId.value != -1) 'category': event.categoryName,
  if (event.fieldDateBegin.value != null) 'begin': dateToString(event.fieldDateBegin.value),
  if (event.fieldDateEnd.value != null) 'end': dateToString(event.fieldDateEnd.value),
  if (event.fieldPeople.value.isNotEmpty) 'people': event.fieldPeople.value,
  if (event.fieldMemo.value.isNotEmpty) 'memo': event.fieldMemo.value,
};

/// Returns [rows] capped at [limit] with the total, telling the model when rows were left out.
Map<String, Object> aiLimitedRows(List<Map<String, Object>> rows, int limit) {
  return <String, Object>{
    'total_matches': rows.length,
    'rows': rows.take(limit).toList(),
    if (rows.length > limit) 'note': 'Only the first $limit of ${rows.length} are listed; narrow the filters.',
  };
}

/// Returns the transaction detail of [data] asked for by [args].
Map<String, Object> _getTransaction(Map<String, dynamic> args, Data data) {
  final Transaction t = aiTransactionFromArgs(args, _argId, data);
  return <String, Object>{
    ...aiTransactionRow(t),
    'account_id': t.fieldAccountId.value,
    'status': t.fieldStatus.value.name,
    if (t.fieldOriginalPayee.value.isNotEmpty) 'original_bank_text': t.fieldOriginalPayee.value,
    if (t.fieldNumber.value.isNotEmpty) 'number': t.fieldNumber.value,
    if (t.isTransfer) 'transfer_transaction_id': t.fieldTransfer.value,
    if (t.isSplit)
      'splits': t.splits
          .map(
            (TransactionSplit split) => <String, Object>{
              'amount': split.fieldAmount.value.asDouble(),
              'category': data.getCategoryNameFromId(split.fieldCategoryId.value),
              'payee': data.getPayeeName(split.fieldPayeeId.value),
              'memo': split.fieldMemo.value,
            },
          )
          .toList(),
  };
}

/// Returns the group key of [t] for [groupBy].
String _groupKeyOf(Transaction t, String groupBy) {
  switch (groupBy) {
    case _groupMonth:
      return dateToString(t.fieldDateTime.value).substring(0, _monthKeyLength);
    case _groupYear:
      return dateToYearString(t.fieldDateTime.value);
    case _groupPayee:
      return aiPayeeOrTransferName(t);
    case _groupAccount:
      return t.accountName;
    default:
      return t.categoryName;
  }
}

/// Returns the accounts of [data] asked for by [args], each with its transaction date range.
Map<String, Object> _listAccounts(Map<String, dynamic> args, Data data) {
  final String search = args.stringArg(_argSearch).toLowerCase();
  final bool includeClosed = args.boolArg(_argIncludeClosed) ?? false;
  final Map<int, List<DateTime>> datesByAccount = <int, List<DateTime>>{};
  for (final Transaction t in data.transactions.iterableList()) {
    final DateTime? date = t.fieldDateTime.value;
    if (date != null) {
      datesByAccount.putIfAbsent(t.fieldAccountId.value, () => <DateTime>[]).add(date);
    }
  }
  final List<Map<String, Object>> rows = data.accounts
      .iterableList()
      .where(
        (Account a) =>
            !a.isFakeAccount() && (includeClosed || a.isOpen) && a.fieldName.value.toLowerCase().contains(search),
      )
      .map((Account a) {
        final List<DateTime> dates = datesByAccount[a.uniqueId] ?? <DateTime>[];
        dates.sort();
        return <String, Object>{
          'id': a.uniqueId,
          'name': a.fieldName.value,
          'type': a.fieldType.value.name,
          'balance': aiRoundToCents(a.balance),
          'currency': a.getAccountCurrencyAsText(),
          'transactions': dates.length,
          if (dates.isNotEmpty) 'first_date': dateToString(dates.first),
          if (dates.isNotEmpty) 'last_date': dateToString(dates.last),
          if (!a.isOpen) 'closed': true,
        };
      })
      .toList();
  return aiLimitedRows(rows, _maxRowLimit);
}

/// Returns the categories of [data] asked for by [args].
Map<String, Object> _listCategories(Map<String, dynamic> args, Data data) {
  final List<Category> categories = aiCategoriesNamed(args.stringArg(_argSearch), data).toList()
    ..sort((Category a, Category b) => a.name.compareTo(b.name));
  return aiLimitedRows(
    categories
        .map(
          (Category c) => <String, Object>{
            'id': c.uniqueId,
            'name': c.name,
            'type': c.fieldType.value.name,
            'transactions': c.fieldTransactionCount.value,
          },
        )
        .toList(),
    _maxNamedItems,
  );
}

/// Returns the events of [data] asked for by [args], latest begin date first.
Map<String, Object> _listEvents(Map<String, dynamic> args, Data data) {
  final String search = args.stringArg(_argSearch).toLowerCase();
  final List<Event> events =
      data.events.iterableList().where((Event e) => e.fieldName.value.toLowerCase().contains(search)).toList()..sort(
        (Event a, Event b) => (b.fieldDateBegin.value ?? DateTime(0)).compareTo(a.fieldDateBegin.value ?? DateTime(0)),
      );
  return aiLimitedRows(events.map(aiEventRow).toList(), _maxNamedItems);
}

/// Returns the payees of [data] asked for by [args], most used first.
Map<String, Object> _listPayees(Map<String, dynamic> args, Data data) {
  final String search = args.stringArg(_argSearch).toLowerCase();
  final List<Payee> payees =
      data.payees.iterableList().where((Payee p) => p.fieldName.value.toLowerCase().contains(search)).toList()
        ..sort((Payee a, Payee b) => b.fieldCount.value.compareTo(a.fieldCount.value));
  return aiLimitedRows(payees.map(aiPayeeRow).toList(), _maxNamedItems);
}

/// Returns the transactions of [data] matching [args], sorted and capped as asked, and remembers them all in [found].
Map<String, Object> _searchTransactions(Map<String, dynamic> givenArgs, Data data, AiFoundTransactions? found) {
  final Map<String, dynamic>? corrected = _accountForPayee(givenArgs, data);
  final Map<String, dynamic> args = corrected ?? givenArgs;
  final List<Transaction> matches = AiTransactionQuery.fromArgs(args, data).run();
  final String sort = args.stringArg(_argSort);
  matches.sort((Transaction a, Transaction b) {
    if (sort == _sortAmountDesc) {
      return b.fieldAmount.value.asDouble().abs().compareTo(a.fieldAmount.value.asDouble().abs());
    }
    final int byDate = Transaction.sortByDateTime(a, b, true);
    return sort == _sortDateAsc ? byDate : -byDate;
  });
  final int limit = args.limitArg(_argLimit, byDefault: _defaultRowLimit, max: _maxRowLimit);
  found?.remember(matches.map((Transaction t) => t.uniqueId));
  return <String, Object>{
    ..._accountForPayeeNote(corrected),
    ...aiLimitedRows(matches.map(aiTransactionRow).toList(), limit),
  };
}

/// Returns the totals of the transactions of [data] matching [args], grouped as asked; split lines count separately.
Map<String, Object> _summarizeTransactions(Map<String, dynamic> givenArgs, Data data) {
  final Map<String, dynamic>? corrected = _accountForPayee(givenArgs, data);
  final Map<String, dynamic> args = corrected ?? givenArgs;
  final AiTransactionQuery query = AiTransactionQuery.fromArgs(args, data);
  final String groupBy = args.stringArg(_argGroupBy);
  final Map<String, _SummaryGroup> groups = <String, _SummaryGroup>{};
  double grandTotal = 0;
  int count = 0;
  for (final Transaction t in data.transactions.getListFlattenSplits(whereClause: query.matches)) {
    final double amount = t.fieldAmount.value.asDouble();
    groups.putIfAbsent(_groupKeyOf(t, groupBy), _SummaryGroup.new).add(amount, t.fieldDateTime.value);
    grandTotal += amount;
    count++;
  }
  final List<MapEntry<String, _SummaryGroup>> sorted = groups.entries.toList()
    ..sort(
      (MapEntry<String, _SummaryGroup> a, MapEntry<String, _SummaryGroup> b) =>
          groupBy == _groupMonth || groupBy == _groupYear
          ? a.key.compareTo(b.key)
          : b.value.total.abs().compareTo(a.value.total.abs()),
    );
  return <String, Object>{
    'transactions': count,
    'total': aiRoundToCents(grandTotal),
    'groups': sorted
        .take(_maxGroups)
        .map((MapEntry<String, _SummaryGroup> entry) => <String, Object>{'key': entry.key, ...entry.value.toRow()})
        .toList(),
    if (sorted.length > _maxGroups) 'note': 'Only the $_maxGroups largest of ${sorted.length} groups are listed.',
    ..._accountForPayeeNote(corrected),
  };
}

/// Returns [args] with an account named as the payee, without account_ids, turned into account_ids: models often
/// name the account they mean as the payee, which would find only the transfers to it from other accounts. Returns
/// null when [args] needs no change. Accounts are looked up in [data].
Map<String, dynamic>? _accountForPayee(Map<String, dynamic> args, Data data) {
  final String payee = args.stringArg(aiArgPayee).toLowerCase();
  if (payee.isEmpty || args.intListArg(aiArgAccountIds).isNotEmpty) {
    return null;
  }
  for (final Account account in data.accounts.iterableList()) {
    if (account.fieldName.value.toLowerCase() == payee) {
      return <String, dynamic>{
        ...args,
        aiArgPayee: '',
        aiArgAccountIds: <int>[account.uniqueId],
      };
    }
  }
  return null;
}

/// Returns the note telling the model that [corrected] arguments, from [_accountForPayee], were used.
Map<String, Object> _accountForPayeeNote(Map<String, dynamic>? corrected) => corrected == null
    ? <String, Object>{}
    : <String, Object>{
        'account_note':
            'The payee named an account: these are the transactions in account id '
            '${corrected.intListArg(aiArgAccountIds).first}.',
      };

/// The running count, total and date span of one group of [_summarizeTransactions].
class _SummaryGroup {
  /// Number of transactions in the group.
  int count = 0;

  /// Earliest date in the group, or null when none has a date.
  DateTime? first;

  /// Latest date in the group, or null when none has a date.
  DateTime? last;

  /// Sum of the amounts in the group.
  double total = 0;

  /// Adds a transaction of [amount] dated [date] to the group.
  void add(double amount, DateTime? date) {
    count++;
    total += amount;
    if (date != null) {
      if (first == null || date.isBefore(first!)) {
        first = date;
      }
      if (last == null || date.isAfter(last!)) {
        last = date;
      }
    }
  }

  /// Returns the group as the fields of a tool result row.
  Map<String, Object> toRow() => <String, Object>{
    'count': count,
    'total': aiRoundToCents(total),
    if (first != null) 'first_date': dateToString(first),
    if (last != null) 'last_date': dateToString(last),
  };
}
