// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/data/helpers/alias_type_helper.dart';
import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_conflicts_helper.dart';
import 'package:money/shared/domain/transfer_destination_rules_helper.dart';
import 'package:money/shared/domain/transfer_linkage_service.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: the transactions to change.
const String _argTransactionIds = 'transaction_ids';

/// Argument: a category full name.
const String _argCategory = 'category';

/// Argument: a category id.
const String _argCategoryId = 'category_id';

/// Argument: one side of a transfer.
const String _argTransactionId = 'transaction_id';

/// Argument: the other side of a transfer.
const String _argOtherTransactionId = 'other_transaction_id';

/// Argument: the payees merged away.
const String _argFromPayeeIds = 'from_payee_ids';

/// Argument: the payee kept.
const String _argToPayeeId = 'to_payee_id';

/// Argument: an alias pattern.
const String _argPattern = 'pattern';

/// Argument: the payee an alias renames to.
const String _argPayeeId = 'payee_id';

/// Argument: the alias pattern is a regular expression.
const String _argIsRegex = 'is_regex';

/// Argument: the account on the other side of a transfer.
const String _argAccountId = 'account_id';

/// Argument: an account type.
const String _argType = 'type';

/// Argument: an ISO 4217 currency code.
const String _argCurrency = 'currency';

/// An ISO 4217 currency code: three capital letters.
final RegExp _currencyCode = RegExp(r'^[A-Z]{3}$');

/// Argument: an event id.
const String _argEventId = 'id';

/// Argument: an event name.
const String _argName = 'name';

/// Argument: an event's first day.
const String _argBegin = 'begin';

/// Argument: an event's last day.
const String _argEnd = 'end';

/// Argument: the people of an event.
const String _argPeople = 'people';

/// Argument: an event's memo.
const String _argMemo = 'memo';

/// Shows a field's old value before its new one in a confirmation line.
const String _changeArrow = ' → ';

/// Most transactions one change may touch.
const int _maxTransactionsPerChange = 500;

/// Transactions a transfer link changes: both sides.
const int _transferSides = 2;

/// Most rows listed in the confirmation dialog; its summary gives the full count.
const int _maxDetailLines = 12;

/// Most similar names suggested when a category name is not found.
const int _maxSuggestions = 10;

/// One event field an event tool sets: its label, its text before and after, and how to set it.
typedef _EventFieldChange = ({String labelKey, String before, String after, void Function(Event event) apply});

/// What the tools tell the model when the user declines.
const String _declinedNote = 'The user declined this change. Do not retry it unless asked.';

/// What the tools tell the model after applying.
const String _appliedNote =
    'Applied as pending edits: nothing is saved until the user saves, and the user can still discard it.';

/// Asks the user to apply a change: [summary] says what changes and [details] lists the rows it touches.
/// Completes with true only when the user agrees.
typedef AiConfirmChange = Future<bool> Function({required String summary, required List<String> details});

/// Returns the tools that change data. Each asks [confirm] first and, when the user agrees, makes the
/// change as pending in-memory edits through the same code as the app's menus. None of them saves:
/// saving, or discarding, stays the user's decision.
List<AiTool> aiWriteTools(Data data, AiConfirmChange confirm) => <AiTool>[
  AiTool(
    name: 'set_category',
    description:
        'Proposes giving one category to transactions. The user confirms in a dialog; the change stays '
        'pending until the user saves. The category must already exist (see list_categories).',
    parameters: <String, Map<String, Object>>{
      _argTransactionIds: aiIntListParam('Ids of the transactions to change.'),
      _argCategory: aiStringParam('Full category name, e.g. "Housing:Condo Fees".'),
      _argCategoryId: aiIntParam('Category id; used instead of the name when given.'),
    },
    required: <String>[_argTransactionIds],
    run: (Map<String, dynamic> args) => _setCategory(args, data, confirm),
  ),
  AiTool(
    name: 'link_transfer',
    description:
        'Proposes linking two existing transactions in different accounts, with opposite amounts, as one '
        'transfer (see find_transfer_matches). The user confirms; the change stays pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argTransactionId: aiIntParam('Id of one side.'),
      _argOtherTransactionId: aiIntParam('Id of the other side.'),
    },
    required: <String>[_argTransactionId, _argOtherTransactionId],
    run: (Map<String, dynamic> args) => _linkTransfer(args, data, confirm),
  ),
  AiTool(
    name: 'make_transfer',
    description:
        'Proposes turning transactions into transfers to another account in the same currency: '
        'an unlinked transaction of the opposite amount already there, dated within $paymentSettleDays days, becomes '
        'the other side; otherwise the other side is added to that account. Use it when the other side was never recorded (money that left one account but never '
        'arrived, a purchase that should become an asset); use link_transfer when both sides exist. Refused when '
        'the other account shows the money never went there: closed at a zero balance, reconciled on or after the '
        'day, or the same amount already transferred with it. The user confirms; the change stays pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argTransactionIds: aiIntListParam('Ids of the transactions to turn into transfers.'),
      _argAccountId: aiIntParam('Id of the account on the other side (see list_accounts).'),
    },
    required: <String>[_argTransactionIds, _argAccountId],
    run: (Map<String, dynamic> args) => _makeTransfer(args, data, confirm),
  ),
  AiTool(
    name: 'add_account',
    description:
        'Proposes adding an open account, for example an asset account for a property bought, so that '
        'make_transfer can move money to it. Its name is made unique. The user confirms; the change stays '
        'pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argName: aiStringParam('Account name, e.g. "RealEstate:Portugal:Condo".'),
      _argType: aiStringParam(
        'Account type.',
        values: selectableAccountTypes.map((AccountType type) => type.name).toList(),
      ),
      _argCurrency: aiStringParam('ISO 4217 currency code, e.g. "EUR".'),
    },
    required: <String>[_argName, _argType, _argCurrency],
    run: (Map<String, dynamic> args) => _addAccount(args, data, confirm),
  ),
  AiTool(
    name: 'merge_payees',
    description:
        'Proposes moving every transaction, split line and alias of some payees to another payee, then '
        'removing the emptied payees. The user confirms; the change stays pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argFromPayeeIds: aiIntListParam('Ids of the payees merged away.'),
      _argToPayeeId: aiIntParam('Id of the payee that remains.'),
    },
    required: <String>[_argFromPayeeIds, _argToPayeeId],
    run: (Map<String, dynamic> args) => _mergePayees(args, data, confirm),
  ),
  AiTool(
    name: 'create_alias',
    description:
        'Proposes an alias that renames to this payee every transaction whose bank text matches the pattern, '
        'now and in future imports. A plain pattern must equal the whole bank text (ignoring case); a regular '
        'expression must match all of it. The user confirms; the change stays pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argPattern: aiStringParam('Bank text to match, e.g. "AMZN MKTP CA", or a regex like "AMZN MKTP.*".'),
      _argPayeeId: aiIntParam('Id of the payee the matching transactions get.'),
      _argIsRegex: aiBoolParam('true when the pattern is a regular expression.'),
    },
    required: <String>[_argPattern, _argPayeeId],
    run: (Map<String, dynamic> args) => _createAlias(args, data, confirm),
  ),
  AiTool(
    name: 'add_event',
    description:
        'Proposes adding a life event (a home, a job, a trip...). Leave out the end date for an ongoing event. '
        'The user confirms; the change stays pending until saved.',
    parameters: _eventParameters,
    required: <String>[_argName, _argBegin],
    run: (Map<String, dynamic> args) => _addEvent(args, data, confirm),
  ),
  AiTool(
    name: 'update_event',
    description:
        'Proposes changing the fields given of one event (see list_events); the others stay as they are. '
        'The user confirms; the change stays pending until saved.',
    parameters: <String, Map<String, Object>>{
      _argEventId: aiIntParam('Id of the event to change.'),
      ..._eventParameters,
    },
    required: <String>[_argEventId],
    run: (Map<String, dynamic> args) => _updateEvent(args, data, confirm),
  ),
];

/// Arguments of the event tools that set an event's fields.
final Map<String, Map<String, Object>> _eventParameters = <String, Map<String, Object>>{
  _argName: aiStringParam('Event name, e.g. "Home:USA:Kirkland".'),
  _argCategory: aiStringParam('Full category name, e.g. "House"; must already exist (see list_categories).'),
  _argCategoryId: aiIntParam('Category id; used instead of the name when given.'),
  _argBegin: aiStringParam('First day, YYYY-MM-DD.'),
  _argEnd: aiStringParam('Last day, YYYY-MM-DD.'),
  _argPeople: aiStringParam('People involved.'),
  _argMemo: aiStringParam('Free note.'),
};

/// Returns what the tools tell the model after [applied] (or not) a change touching [count] rows.
Map<String, Object> _outcome(bool applied, int count) => applied
    ? <String, Object>{'applied': true, 'changed': count, 'note': _appliedNote}
    : <String, Object>{'applied': false, 'note': _declinedNote};

/// Asks the user through [confirm] to apply the change [summary] describes, listing [details]; when the user
/// agrees, makes it with [apply] and returns its result, otherwise returns the declined outcome.
Future<Map<String, Object>> _confirmThenApply(
  AiConfirmChange confirm, {
  required String summary,
  required List<String> details,
  required Map<String, Object> Function() apply,
}) async {
  final bool applied = await confirm(summary: summary, details: details);
  return applied ? apply() : _outcome(false, 0);
}

/// Returns one confirmation-dialog line describing [t].
String _detailLine(Transaction t) =>
    '${dateToString(t.fieldDateTime.value)}   ${t.accountName}   ${t.fieldAmount.value}   ${aiPayeeOrTransferName(t)}';

/// Returns the confirmation-dialog line of [t] becoming a transfer with [to] in [data], with its category before and
/// after when that changes ([usualTransferCategoryIdOf]).
String _transferDetailLine(Transaction t, Account to, Data data) {
  final int? categoryId = usualTransferCategoryIdOf(t, to, data.getTransactions());
  return categoryId == null || categoryId == t.fieldCategoryId.value
      ? _detailLine(t)
      : '${_detailLine(t)}   ${t.categoryName}$_changeArrow${data.getCategoryNameFromId(categoryId)}';
}

/// Returns the first [_maxDetailLines] dialog lines for [transactions].
List<String> _detailLines(Iterable<Transaction> transactions) =>
    transactions.take(_maxDetailLines).map(_detailLine).toList();

/// Returns the live category of [data] that [args] names by id or full name, or throws listing similar names.
/// A deleted category is never returned.
Category _categoryFromArgs(Map<String, dynamic> args, Data data) {
  final int? id = args.intArg(_argCategoryId);
  final Category? byId = id == null ? null : data.categories.get(id);
  if (byId != null && !byId.isDeleted) {
    return byId;
  }
  final String name = args.stringArg(_argCategory);
  final List<Category> similar = name.isEmpty ? <Category>[] : aiCategoriesNamed(name, data).toList();
  final Category? byName = similar.firstWhereOrNull((Category c) => c.name.toLowerCase() == name.toLowerCase());
  if (byName != null) {
    return byName;
  }
  throw ArgumentError(
    'No category "${args[_argCategory] ?? id}". Similar: '
    '${similar.take(_maxSuggestions).map((Category c) => c.name).join(', ')}. The AI cannot create categories.',
  );
}

/// Returns the live transactions of [data] that [args] lists under [key], or throws when any id is unknown.
List<Transaction> _transactionsFromArgs(Map<String, dynamic> args, String key, Data data) {
  final List<int> ids = args.intListArg(key);
  if (ids.isEmpty || ids.length > _maxTransactionsPerChange) {
    throw ArgumentError('Give between 1 and $_maxTransactionsPerChange transaction ids in $key.');
  }
  return ids.map((int id) => aiItemById(id, data.transactions, 'search_transactions')).toList();
}

/// Proposes, then makes, the alias [args] describes, and applies it to the matching transactions.
Future<Map<String, Object>> _createAlias(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final String pattern = args.stringArg(_argPattern);
  final Payee payee = aiPayeeFromArgs(args, _argPayeeId, data);
  final AliasType type = (args.boolArg(_argIsRegex) ?? false) ? AliasType.regex : AliasType.none;
  if (pattern.isEmpty) {
    throw ArgumentError('Give the bank text to match in $_argPattern.');
  }
  if (type == AliasType.regex && tryParseAliasRegex(pattern) == null) {
    throw ArgumentError('Invalid regular expression: $pattern');
  }
  final Alias preview = Alias(id: -1, pattern: pattern, flags: type.index, payeeId: payee.uniqueId, data: data);
  final List<Transaction> renamed = data.transactionsRenamedBy(preview).toList();
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(
      AppTranslationKeys.aiChangeCreateAlias,
      params: <String, String>{'pattern': pattern, 'payee': payee.fieldName.value, 'count': '${renamed.length}'},
    ),
    details: _detailLines(renamed),
    apply: () {
      final Alias alias = data.aliases.addNewAlias(pattern: pattern, type: type, payeeId: payee.uniqueId);
      final int count = data.applyAlias(alias);
      data.updateAll();
      return _outcome(true, count);
    },
  );
}

/// Proposes, then adds, the event [args] describes.
Future<Map<String, Object>> _addEvent(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  if (args.stringArg(_argName).isEmpty || args.dateArg(_argBegin) == null) {
    throw ArgumentError('Give the event $_argName and its $_argBegin date (YYYY-MM-DD).');
  }
  final List<_EventFieldChange> changes = _eventChanges(args, null, data);
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(
      AppTranslationKeys.aiChangeAddEvent,
      params: <String, String>{'name': args.stringArg(_argName)},
    ),
    details: changes.map(_eventChangeLine).toList(),
    apply: () {
      // A new event starts with today as its end; leave it ongoing unless an end is given.
      final Event event = data.events.addNewEvent()..fieldDateEnd.value = null;
      for (final _EventFieldChange change in changes) {
        change.apply(event);
      }
      data.updateAll();
      return <String, Object>{..._outcome(true, 1), 'event': aiEventRow(event)};
    },
  );
}

/// Proposes, then makes, the event change [args] describes.
Future<Map<String, Object>> _updateEvent(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final Event event = aiItemById(args.intArg(_argEventId), data.events, 'list_events');
  final List<_EventFieldChange> changes = _eventChanges(args, event, data);
  if (changes.isEmpty) {
    throw ArgumentError('Give at least one field to change.');
  }
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(AppTranslationKeys.aiChangeUpdateEvent, params: <String, String>{'name': event.eventName}),
    details: changes.map(_eventChangeLine).toList(),
    apply: () {
      event.stashValueBeforeEditing();
      for (final _EventFieldChange change in changes) {
        change.apply(event);
      }
      data.notifyMutationChanged(mutation: MutationType.changed, moneyObject: event, recalculateBalances: false);
      data.updateAll();
      return <String, Object>{..._outcome(true, 1), 'event': aiEventRow(event)};
    },
  );
}

/// Returns the changes [args] makes to [event] (null for a new one): only the fields it gives that differ.
/// Categories are looked up in [data]. Throws when a date is not a date, a category is unknown, or the event would
/// end before it begins.
List<_EventFieldChange> _eventChanges(Map<String, dynamic> args, Event? event, Data data) {
  final List<_EventFieldChange> changes = <_EventFieldChange>[];

  /// Adds the change of the field labelled [labelKey] from [before] to [after], made by [apply], when they differ.
  void add(String labelKey, String before, String after, void Function(Event event) apply) {
    if (before != after) {
      changes.add((labelKey: labelKey, before: before, after: after, apply: apply));
    }
  }

  /// Returns the date argument [key], null when not given; throws when given but not a date.
  DateTime? dateOf(String key) {
    if (args.stringArg(key).isEmpty) {
      return null;
    }
    return args.dateArg(key) ?? (throw ArgumentError('$key must be a date like 2024-03-31.'));
  }

  final String name = args.stringArg(_argName);
  if (name.isNotEmpty) {
    add(AppTranslationKeys.fieldName, event?.fieldName.value ?? '', name, (Event e) => e.fieldName.value = name);
  }
  if (args.containsKey(_argCategory) || args.containsKey(_argCategoryId)) {
    final Category category = _categoryFromArgs(args, data);
    add(
      AppTranslationKeys.fieldCategory,
      event?.categoryName ?? '',
      category.name,
      (Event e) => e.fieldCategoryId.value = category.uniqueId,
    );
  }
  final DateTime? begin = dateOf(_argBegin);
  final DateTime? end = dateOf(_argEnd);
  final DateTime? newBegin = begin ?? event?.fieldDateBegin.value;
  final DateTime? newEnd = end ?? event?.fieldDateEnd.value;
  if (newBegin != null && newEnd != null && newEnd.isBefore(newBegin)) {
    throw ArgumentError('The end date ${dateToString(newEnd)} is before the begin date ${dateToString(newBegin)}.');
  }
  if (begin != null) {
    add(AppTranslationKeys.fieldBegins, _dateText(event?.fieldDateBegin.value), dateToString(begin), (Event e) {
      e.fieldDateBegin.value = begin;
    });
  }
  if (end != null) {
    add(AppTranslationKeys.fieldEnds, _dateText(event?.fieldDateEnd.value), dateToString(end), (Event e) {
      e.fieldDateEnd.value = end;
    });
  }
  if (args.containsKey(_argPeople)) {
    final String people = args.stringArg(_argPeople);
    add(AppTranslationKeys.fieldPeople, event?.fieldPeople.value ?? '', people, (Event e) {
      e.fieldPeople.value = people;
    });
  }
  if (args.containsKey(_argMemo)) {
    final String memo = args.stringArg(_argMemo);
    add(AppTranslationKeys.fieldMemo, event?.fieldMemo.value ?? '', memo, (Event e) => e.fieldMemo.value = memo);
  }
  return changes;
}

/// Returns the confirmation-dialog line of [change]: its label, then its old value (when any) and new value.
String _eventChangeLine(_EventFieldChange change) {
  final String label = AppL10n.tr(change.labelKey);
  return change.before.isEmpty ? '$label: ${change.after}' : '$label: ${change.before}$_changeArrow${change.after}';
}

/// Returns [date] as YYYY-MM-DD, or an empty string when there is none.
String _dateText(DateTime? date) => date == null ? '' : dateToString(date);

/// Proposes, then makes, the transfer link [args] describes.
Future<Map<String, Object>> _linkTransfer(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final Transaction a = aiTransactionFromArgs(args, _argTransactionId, data);
  final Transaction b = aiTransactionFromArgs(args, _argOtherTransactionId, data);
  if (!canLinkAsTransfer(a, b)) {
    throw ArgumentError(
      'Cannot link them: a transfer needs two different transactions, in different accounts, neither already '
      'a transfer, with opposite amounts.',
    );
  }
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(AppTranslationKeys.aiChangeLinkTransfer),
    details: _detailLines(<Transaction>[a, b]),
    apply: () {
      final bool linked = data.convertDisconnectedTransactionsToTransfer(transaction: a, relatedTransaction: b);
      return _outcome(linked, linked ? _transferSides : 0);
    },
  );
}

/// Proposes, then makes, the transfers [args] describes; throws when a transaction is already a transfer, or is in
/// the destination account or in another currency (the other side would get the same amount), or when the other
/// side it would add contradicts the records of either account ([_transferConflictsOf]).
Future<Map<String, Object>> _makeTransfer(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final List<Transaction> transactions = _transactionsFromArgs(args, _argTransactionIds, data);
  final Account to = aiItemById(args.intArg(_argAccountId), data.accounts, 'list_accounts');
  for (final Transaction t in transactions) {
    final Account? from = data.accounts.get(t.fieldAccountId.value);
    if (t.isTransfer ||
        from == null ||
        from.uniqueId == to.uniqueId ||
        from.getAccountCurrencyAsText() != to.getAccountCurrencyAsText()) {
      throw ArgumentError(
        'Cannot make transaction ${t.uniqueId} a transfer to ${to.fieldName.value}: it must not be a transfer '
        'already, and must be in another account of the same currency (${to.getAccountCurrencyAsText()}).',
      );
    }
  }
  final List<String> conflicts = _transferConflictsOf(transactions, to, data);
  if (conflicts.isNotEmpty) {
    throw ArgumentError(
      '${conflicts.join(' ')} Do not guess another account: if find_transfer_matches finds the other side in '
      '${to.fieldName.value}, link_transfer it; otherwise tell the user what you found and ask which account the '
      'money came from or went to.',
    );
  }
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(
      AppTranslationKeys.aiChangeMakeTransfer,
      params: <String, String>{'account': to.fieldName.value, 'count': '${transactions.length}'},
    ),
    details: transactions.take(_maxDetailLines).map((Transaction t) => _transferDetailLine(t, to, data)).toList(),
    apply: () => _outcome(true, moveTransactionsToAccount(transactions, to, data)),
  );
}

/// Returns why turning [transactions] into transfers to [to] would record money the books show never moved that way
/// ([TransferConflicts]), one sentence per problem; empty when none.
List<String> _transferConflictsOf(List<Transaction> transactions, Account to, Data data) {
  final String toName = to.fieldName.value;
  final TransferConflicts records = TransferConflicts(data.transactions.iterableList());
  final List<String> conflicts = <String>[
    if (TransferConflicts.isClosedAtZero(to))
      '$toName is closed at a zero balance: a new transaction there would leave it off zero.',
  ];
  for (final Transaction t in transactions) {
    final String row = 'Transaction ${t.uniqueId} (${dateToString(t.fieldDateTime.value)}, ${t.amount})';
    final DateTime? reconciledThrough = records.reconciledThroughOf(t, to);
    if (reconciledThrough != null) {
      conflicts.add(
        '$row: $toName is reconciled through ${dateToString(reconciledThrough)}, so its bank statements already '
        'agree without this money: it did not come from or go to $toName.',
      );
    }
    final Transaction? copy = records.copiedTransferOf(t, to);
    if (copy != null) {
      conflicts.add(
        '$row: ${t.accountName} already holds transfer ${copy.uniqueId} of the same amount with $toName on '
        '${dateToString(copy.fieldDateTime.value)}: it is the same payment recorded twice, not a missing transfer; '
        'the user should delete one of them in the app.',
      );
    }
  }
  return conflicts;
}

/// Proposes, then adds, the account [args] describes; throws when its name, type or currency is missing or wrong.
Future<Map<String, Object>> _addAccount(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final String name = args.stringArg(_argName).trim();
  final String currency = args.stringArg(_argCurrency).trim().toUpperCase();
  final String typeName = args.stringArg(_argType).toLowerCase();
  final AccountType? type = selectableAccountTypes.firstWhereOrNull(
    (AccountType t) => t.name.toLowerCase() == typeName,
  );
  if (name.isEmpty || type == null || !_currencyCode.hasMatch(currency)) {
    throw ArgumentError(
      'Give a $_argName, a $_argType among ${selectableAccountTypes.map((AccountType t) => t.name).join(', ')}, '
      'and a $_argCurrency code like EUR.',
    );
  }
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(AppTranslationKeys.aiChangeAddAccount, params: <String, String>{'name': name}),
    details: <String>[
      '${AppL10n.tr(AppTranslationKeys.fieldType)}: ${getTypeAsText(type)}',
      '${AppL10n.tr(AppTranslationKeys.fieldCurrency)}: $currency',
    ],
    apply: () {
      final Account account = addAccountForSuggestion(data, name: name, type: type, currency: currency);
      data.updateAll();
      return <String, Object>{..._outcome(true, 1), 'account_id': account.uniqueId, 'name': account.fieldName.value};
    },
  );
}

/// Proposes, then makes, the payee merge [args] describes.
Future<Map<String, Object>> _mergePayees(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final Payee to = aiPayeeFromArgs(args, _argToPayeeId, data);
  final List<Payee> from = args
      .intListArg(_argFromPayeeIds)
      .where((int id) => id != to.uniqueId)
      .map((int id) => aiItemById(id, data.payees, 'list_payees'))
      .toList();
  if (from.isEmpty) {
    throw ArgumentError('Give at least one payee id, other than $_argToPayeeId, in $_argFromPayeeIds.');
  }
  final List<int> fromIds = from.map((Payee p) => p.uniqueId).toList();
  final int movedCount = data.transactions.ofPayees(fromIds).length;
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(
      AppTranslationKeys.aiChangeMergePayees,
      params: <String, String>{'payee': to.fieldName.value, 'count': '$movedCount'},
    ),
    details: from.map((Payee p) => p.fieldName.value).toList(),
    apply: () => _outcome(true, Data().mergePayeesInto(fromIds, to.uniqueId)),
  );
}

/// Proposes, then makes, the category change [args] describes.
Future<Map<String, Object>> _setCategory(Map<String, dynamic> args, Data data, AiConfirmChange confirm) async {
  final List<Transaction> transactions = _transactionsFromArgs(args, _argTransactionIds, data);
  final Category category = _categoryFromArgs(args, data);
  return _confirmThenApply(
    confirm,
    summary: AppL10n.tr(
      AppTranslationKeys.aiChangeSetCategory,
      params: <String, String>{'category': category.name, 'count': '${transactions.length}'},
    ),
    details: _detailLines(transactions),
    apply: () {
      applyCategory(transactions, category, data);
      return _outcome(true, transactions.length);
    },
  );
}
