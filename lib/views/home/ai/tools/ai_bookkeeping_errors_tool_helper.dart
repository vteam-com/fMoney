// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'dart:convert';

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/statement_gaps_helper.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_chat_service.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: only findings of this kind.
const String _argKind = 'kind';

/// Argument: most findings returned.
const String _argLimit = 'limit';

/// Findings returned when the model does not ask for a number.
const int _defaultFindings = 15;

/// Most findings one result returns, so it fits in the model's context.
const int _maxFindings = 40;

/// Transactions listed per finding; the others are counted.
const int _rowsPerFinding = 3;

/// Statement gaps listed; the others are counted.
const int _maxStatementGaps = 10;

/// Most days between two entries of the same amount that count as the same money.
const int _maxDaysApart = 3;

/// Most days between the two sides of a transfer between two currencies.
const int _maxCrossCurrencyDays = 7;

/// Largest relative difference, after conversion, between the two sides of a transfer between two currencies.
const double _crossCurrencyTolerance = 0.1;

/// Share of a typical month of income from which an amount is worth checking.
const double _significantShareOfMonth = 0.25;

/// How many times its amount a transfer with the wrong sign on one side puts the total off.
const int _wrongSignFactor = 2;

/// Smallest balance, without sign, that is not zero.
const double _minBalance = 0.01;

/// Id meaning "no category".
/// Severity of a finding that is very likely wrong.
const String _severityError = 'likely_error';

/// Severity of a finding worth a look.
const String _severityReview = 'review';

/// Kind: an entry made only to force a balance.
const String _kindBalanceFix = 'balance_fix';

/// Kind: the same amount twice in one account.
const String _kindDuplicate = 'duplicate';

/// Kind: the same amount in the same direction in two accounts.
const String _kindSameSign = 'same_direction_pair';

/// Kind: a balance that cannot be below zero is.
const String _kindNegativeBalance = 'impossible_negative_balance';

/// Kind: a closed account still holds money.
const String _kindClosedBalance = 'closed_account_balance';

/// Kind: the two sides of a transfer between two currencies, not linked.
const String _kindCrossCurrency = 'unlinked_currency_transfer';

/// Kind: a large amount with no category.
const String _kindUncategorized = 'large_uncategorized';

/// Kind: missing or unreconciled statements.
const String _kindStatementGap = 'statement_gap';

/// Kind of each Assistant rule's findings.
const Map<SuggestionKind, String> _assistantKinds = <SuggestionKind, String>{
  SuggestionKind.wealthMovement: 'purchase_or_sale_as_income_or_expense',
  SuggestionKind.unlinkedTransfer: 'unlinked_transfer',
  SuggestionKind.uncategorized: 'uncategorized_known_payee',
  SuggestionKind.parentlessCategory: 'category_without_parent',
  SuggestionKind.untypedCategory: 'category_without_type',
  SuggestionKind.danglingTransfer: 'broken_transfer',
  SuggestionKind.usualTransfer: 'missed_transfer',
  SuggestionKind.cardPayment: 'missed_card_payment',
  SuggestionKind.misdirectedTransfer: 'transfer_to_wrong_account',
  SuggestionKind.cardBalanceTransfer: 'card_balance_not_moved',
  SuggestionKind.duplicateImport: 'imported_twice',
};

/// What each kind of finding means, why it matters and how to fix it.
final Map<String, String> _problems = <String, String>{
  _kindBalanceFix:
      'Entered only to force the balance: the real error behind it is still hidden. Compare the account with a '
      'statement around its date to find what is missing or wrong, then remove it.',
  _kindDuplicate:
      'The same amount entered twice in one account within $_maxDaysApart days (for example once as a transfer and '
      'once as a deposit): if it happened once, delete one of them in the app.',
  _kindSameSign:
      'The same amount comes into (or goes out of) two accounts within $_maxDaysApart days. If it is one transfer, '
      'one side has the wrong sign and the total is off by twice the amount: fix the sign in the app, then '
      'link_transfer the two.',
  _kindNegativeBalance:
      'A bank, cash or asset account cannot be below zero: money in is missing, or money out is wrong or counted '
      'twice. Check its largest transactions and its statements (search_transactions sorted by amount).',
  _kindClosedBalance: 'A closed account whose balance is not zero: an entry is missing or wrong.',
  _kindCrossCurrency:
      'Money leaves one account and about the same value, after currency conversion, arrives in an account in '
      'another currency within $_maxCrossCurrencyDays days, not as a transfer: probably the same money counted as '
      'unrelated income and expense. Make it a transfer in the app.',
  _kindUncategorized:
      'A large amount with no category (or only a placeholder like ???), not a transfer: reports cannot tell where the money went or came from. '
      'Fix: set_category, or make it a transfer to the account it went to or came from, only when that account is '
      'known (find_transfer_matches finds the other side: link_transfer it; or the user names it); otherwise ask.',
  _assistantKinds[SuggestionKind.wealthMovement]!:
      'Large amounts recorded as income or expense that look like buying or selling something owned, or a loan: '
      'they belong in an asset or loan account as transfers. The Assistant can move them.',
  _assistantKinds[SuggestionKind.unlinkedTransfer]!:
      'Pairs of opposite amounts in two accounts recorded separately instead of as one transfer. Fix: '
      'link_transfer each pair.',
  _assistantKinds[SuggestionKind.uncategorized]!:
      'Uncategorized transactions whose payee usually has a category (usual_category). Fix: set_category.',
  _assistantKinds[SuggestionKind.parentlessCategory]!:
      'Categories named with a full path but not attached to their parent.',
  _assistantKinds[SuggestionKind.untypedCategory]!:
      'Categories typed neither income nor expense: income and expense reports skip them.',
  _assistantKinds[SuggestionKind.danglingTransfer]!: 'Transfers whose other side is missing or points elsewhere.',
  _assistantKinds[SuggestionKind.usualTransfer]!:
      'Transactions whose payee or memo was usually recorded as a transfer to another account, some filed in a '
      'category since, with the same payee and amount '
      '(accounts): the money is missing from that account. A subject naming one account is the one they go to, '
      'told by matching amounts, card statements and the dates of earlier transfers; one naming several could not be '
      'told. Fix: '
      'make_transfer each to its account; when it could not be told, pick per transaction or ask the user.',
  _assistantKinds[SuggestionKind.misdirectedTransfer]!:
      'Transfers of a payee paid to two accounts the same day, one bill each, both recorded to one account: the one '
      'that does not match that account\'s statement belongs to the account that received nothing that day '
      '(accounts). Fix: change each transfer\'s account to it in the transaction editor; the Assistant can do it.',
  _assistantKinds[SuggestionKind.cardPayment]!:
      'Uncategorized payments that each equal a credit card\'s balance shortly before, as an automatic payment of '
      'its statement does: the card never shows them as paid and its balance keeps growing. Fix: make_transfer '
      'each to that card (accounts).',
  _assistantKinds[SuggestionKind.cardBalanceTransfer]!:
      'A credit card left owing a balance that the first payment of the card replacing it also pays: the balance '
      'moved to the new card without a transfer. The Assistant can record the transfer between the two cards.',
  _assistantKinds[SuggestionKind.duplicateImport]!:
      'Transactions imported twice: same bank id and amount as an earlier import of the account, a few days apart. '
      'The copies throw the balance and the statements off. The Assistant can delete the copies.',
};

/// Account types whose balance cannot be below zero.
const Set<AccountType> _neverNegative = <AccountType>{
  AccountType.checking,
  AccountType.savings,
  AccountType.moneyMarket,
  AccountType.cash,
  AccountType.asset,
};

/// Category or payee names of entries made only to force a balance, like "???:FixBalance".
final RegExp _balanceFixName = RegExp(
  r'fix\s*balance|balance\s*(fix|adjust)|adjust\w*\s*balance|suspense|\bplug\b',
  caseSensitive: false,
);

/// Category names that only stand for "unknown", like "???": as good as no category.
final RegExp _placeholderCategoryName = RegExp(r'^\?+$');

/// Words of a payee name: runs of letters, compared to tell two payees apart.
final RegExp _payeeWord = RegExp(r'[a-z]{3,}');

/// Reference numbers in a payee name (a CUSIP, a payment reference): runs of letters and digits with a digit.
final RegExp _payeeReference = RegExp(r'[a-z0-9]*[0-9][a-z0-9]*');

/// Shortest reference number that tells two payees apart.
const int _minReferenceLength = 5;

/// Stretches with no transactions listed per account in the statement gaps; the newest are kept.
const int _maxStretchesPerAccount = 3;

/// Returns the tool that audits the books in one call and ranks what looks wrong, remembering the transactions
/// involved in [found]: the app does the checks on [data], so the model only explains them.
AiTool aiBookkeepingErrorsTool(Data data, [AiFoundTransactions? found]) => AiTool(
  name: 'find_bookkeeping_errors',
  description:
      'Audits all accounts and returns what looks wrong, likely errors first, then by money involved: entries '
      'made only to force a balance (???, fix balance), the same amount entered twice in one account, the same '
      'amount coming in (or going out) of two accounts (one side of a transfer with the wrong sign), bank, cash or '
      'asset accounts below zero, closed accounts still holding money, transfers between two currencies not '
      'linked, large amounts with no category, unlinked or broken transfers, payments usually recorded as '
      'transfers, uncategorized transactions whose '
      'payee has a usual category, purchases or sales recorded as income or expense, category setup, and missing '
      'or unreconciled statements. what_each_kind_means explains each kind found and its fix. Each finding has '
      'its impact (money involved, in the default currency) and its largest transactions. show_transactions with '
      'last_found shows every transaction found.',
  parameters: <String, Map<String, Object>>{
    _argKind: aiStringParam(
      'Only findings of this kind; omit for all.',
      values: <String>[
        _kindBalanceFix,
        _kindDuplicate,
        _kindSameSign,
        _kindNegativeBalance,
        _kindClosedBalance,
        _kindCrossCurrency,
        _kindUncategorized,
        ..._assistantKinds.values,
        _kindStatementGap,
      ],
    ),
    _argLimit: aiIntParam('Most findings returned; $_defaultFindings by default, at most $_maxFindings.'),
  },
  run: (Map<String, dynamic> args) async => _findBookkeepingErrors(args, data, found),
);

/// One problem found: its kind, how sure it is, the money involved and the transactions behind it.
class _Finding {
  /// Creates a finding of [kind] about [transactions], very likely wrong when [isLikelyError], with [impact] in
  /// the default currency, with extra [details].
  const _Finding({
    required this.kind,
    required this.isLikelyError,
    required this.impact,
    this.transactions = const <Transaction>[],
    this.details = const <String, Object>{},
  });

  /// Facts about the finding that are not transactions, such as an account and its balance.
  final Map<String, Object> details;

  /// Money involved, without sign, in the default currency; ranks the findings.
  final double impact;

  /// True when the finding is very likely wrong rather than worth a look.
  final bool isLikelyError;

  /// Kind of check that found it.
  final String kind;

  /// Transactions involved, in the order they are listed.
  final List<Transaction> transactions;

  /// Returns this finding as a row for the tool result, listing [_rowsPerFinding] transactions at most.
  Map<String, Object> toJson() => <String, Object>{
    'kind': kind,
    'severity': isLikelyError ? _severityError : _severityReview,
    'impact': aiRoundToCents(impact),
    ...details,
    if (transactions.isNotEmpty) 'transactions': transactions.take(_rowsPerFinding).map(aiTransactionRow).toList(),
    if (transactions.length > _rowsPerFinding) 'more_transactions': transactions.length - _rowsPerFinding,
  };
}

/// Runs every check on [data], ranks the findings and returns those [args] asks for, with the statement gaps;
/// remembers every transaction found in [found].
Map<String, Object> _findBookkeepingErrors(Map<String, dynamic> args, Data data, AiFoundTransactions? found) {
  final String kind = args.stringArg(_argKind);
  final int limit = args.limitArg(_argLimit, byDefault: _defaultFindings, max: _maxFindings);
  final List<Transaction> live = data.transactions.iterableList().where(aiIsLive).toList();
  final double significant = typicalMonthlyAmount(live) * _significantShareOfMonth;
  final List<Transaction> large = live.where((Transaction t) => _impactOf(t) >= significant).toList();

  final List<BookkeepingSuggestion> suggestions = findBookkeepingSuggestions(data);
  final List<_Finding> currencyTransfers = _crossCurrencyTransfers(large);
  final List<_Finding> own = <_Finding>[
    ..._balanceFixes(live),
    ..._duplicates(large),
    ..._sameDirectionPairs(large),
    ..._balanceFindings(data),
    ...currencyTransfers,
    // The category rules are about how categories are set up: their transactions still count as uncategorized.
    ..._largeUncategorized(large, <int>{
      for (final BookkeepingSuggestion s in suggestions)
        if (s.categories.isEmpty)
          for (final Transaction t in s.transactions) t.uniqueId,
      ..._idsOf(currencyTransfers),
    }),
  ];
  final Set<int> ownIds = _idsOf(own);
  final List<_Finding> all =
      <_Finding>[
        ...own,
        ...suggestions.map((BookkeepingSuggestion s) => _assistantFinding(s, ownIds)),
      ].where((_Finding f) => kind.isEmpty || f.kind == kind).toList()..sort(
        (_Finding a, _Finding b) =>
            a.isLikelyError != b.isLikelyError ? (a.isLikelyError ? -1 : 1) : b.impact.compareTo(a.impact),
      );

  found?.remember(_idsOf(all));
  final Map<String, int> byKind = <String, int>{};
  for (final _Finding f in all) {
    byKind[f.kind] = (byKind[f.kind] ?? 0) + 1;
  }
  final List<Map<String, Object>> gaps = kind.isEmpty || kind == _kindStatementGap
      ? _statementGapRows(data)
      : <Map<String, Object>>[];
  final List<Map<String, Object>> rows = all.take(limit).map((_Finding f) => f.toJson()).toList();
  // Long memos can make the rows too large for the model: the lowest-ranked findings give way.
  Map<String, Object> result() => <String, Object>{
    'total_findings': all.length,
    'findings_by_kind': byKind,
    'what_each_kind_means': <String, String>{for (final String k in byKind.keys) k: _problems[k]!},
    'findings': rows,
    if (all.length > rows.length)
      'note': 'Only the first ${rows.length} are listed; call again with kind to see the others.',
    if (gaps.isNotEmpty) 'statement_gaps': aiLimitedRows(gaps, _maxStatementGaps),
    if (all.isEmpty && gaps.isEmpty) 'note': 'No problem found.',
  };
  while (rows.length > 1 && jsonEncode(result()).length > aiMaxToolResultChars) {
    rows.removeLast();
  }
  return result();
}

/// Returns a finding for each of [live] whose category or payee says it was entered only to force a balance.
List<_Finding> _balanceFixes(List<Transaction> live) => <_Finding>[
  for (final Transaction t in live)
    if (!t.isSplit &&
        t.fieldAmount.value.asDouble() != 0 &&
        (_balanceFixName.hasMatch(t.categoryName) || _balanceFixName.hasMatch(t.payeeName)))
      _Finding(
        kind: _kindBalanceFix,
        isLikelyError: true,
        impact: _impactOf(t),
        transactions: <Transaction>[t],
      ),
];

/// Returns a finding for each pair of [large] transactions with the same amount, a few days apart, in one account.
List<_Finding> _duplicates(List<Transaction> large) => <_Finding>[
  for (final (Transaction a, Transaction b) in _sameAmountPairs(
    large,
    (Transaction a, Transaction b) => a.fieldAccountId.value == b.fieldAccountId.value && _couldBeSameEntry(a, b),
  ))
    _Finding(
      kind: _kindDuplicate,
      isLikelyError: true,
      impact: _impactOf(a),
      transactions: <Transaction>[a, b],
    ),
];

/// Returns a finding for each pair of [large] transactions, neither a transfer, with the same amount in the same
/// direction in two accounts a few days apart: one transfer recorded with the wrong sign on one side.
List<_Finding> _sameDirectionPairs(List<Transaction> large) => <_Finding>[
  for (final (Transaction a, Transaction b) in _sameAmountPairs(
    large,
    (Transaction a, Transaction b) =>
        a.fieldAccountId.value != b.fieldAccountId.value && !a.isTransfer && !b.isTransfer,
  ))
    _Finding(
      kind: _kindSameSign,
      isLikelyError: true,
      impact: _impactOf(a) * _wrongSignFactor,
      transactions: <Transaction>[a, b],
    ),
];

/// Returns a finding for each open account whose balance cannot be below zero but is, and for each closed
/// account that still holds money, among the accounts of [data].
List<_Finding> _balanceFindings(Data data) {
  final List<_Finding> findings = <_Finding>[];
  for (final Account account in data.accounts.iterableList()) {
    final double balance = account.balance;
    if (account.isFakeAccount() || balance.abs() < _minBalance) {
      continue;
    }
    final Map<String, Object> details = <String, Object>{
      'account': account.fieldName.value,
      'account_id': account.uniqueId,
      'account_type': account.fieldType.value.name,
      'balance': aiRoundToCents(balance),
      'currency': account.getAccountCurrencyAsText(),
    };
    if (_neverNegative.contains(account.fieldType.value) && balance < 0) {
      findings.add(
        _Finding(
          kind: _kindNegativeBalance,
          isLikelyError: true,
          impact: account.toNormalized(balance).abs(),
          details: details,
        ),
      );
    } else if (account.isClosed()) {
      findings.add(
        _Finding(
          kind: _kindClosedBalance,
          isLikelyError: false,
          impact: account.toNormalized(balance).abs(),
          details: details,
        ),
      );
    }
  }
  return findings;
}

/// Returns a finding for each money out of [large] that about the same value, after conversion, enters an account
/// in another currency within days, neither side a transfer: one transfer recorded as two unrelated entries.
List<_Finding> _crossCurrencyTransfers(List<Transaction> large) {
  final List<Transaction> pool = sortOldestFirst(
    large.where((Transaction t) => isTransferMatchEligible(t, includeClosedAccounts: true)).toList(),
  );
  final Set<int> used = <int>{};
  final List<_Finding> findings = <_Finding>[];
  for (int i = 0; i < pool.length; i++) {
    final Transaction a = pool[i];
    if (used.contains(a.uniqueId)) {
      continue;
    }
    Transaction? best;
    double bestGap = _crossCurrencyTolerance;
    for (int j = i + 1; j < pool.length && _daysApart(a, pool[j]) <= _maxCrossCurrencyDays; j++) {
      final Transaction b = pool[j];
      final double gap = _conversionGap(a, b);
      if (!used.contains(b.uniqueId) && a.currency != b.currency && gap <= bestGap) {
        best = b;
        bestGap = gap;
      }
    }
    if (best != null) {
      used
        ..add(a.uniqueId)
        ..add(best.uniqueId);
      findings.add(
        _Finding(
          kind: _kindCrossCurrency,
          isLikelyError: false,
          impact: _impactOf(a),
          transactions: <Transaction>[a, best],
        ),
      );
    }
  }
  return findings;
}

/// Returns a finding for each of [large] with no category, not a transfer or split, and not in [explained].
List<_Finding> _largeUncategorized(List<Transaction> large, Set<int> explained) => <_Finding>[
  for (final Transaction t in large)
    if (!t.isTransfer &&
        !t.isSplit &&
        (t.fieldCategoryId.value == unsetId || _placeholderCategoryName.hasMatch(t.categoryName)) &&
        !explained.contains(t.uniqueId))
      _Finding(
        kind: _kindUncategorized,
        isLikelyError: false,
        impact: _impactOf(t),
        transactions: <Transaction>[t],
      ),
];

/// Returns the finding of an Assistant [suggestion]. Its transactions not in [reported] (found by the other
/// checks) come first, largest first, and the largest of them is its impact: a rule's findings span years, so
/// their sum would outrank real errors. Only broken transfers are likely errors; the rest is worth a look.
_Finding _assistantFinding(BookkeepingSuggestion suggestion, Set<int> reported) {
  final List<Transaction> transactions = suggestion.transactions.toList()
    ..sort((Transaction a, Transaction b) {
      final bool aReported = reported.contains(a.uniqueId);
      return aReported != reported.contains(b.uniqueId) ? (aReported ? 1 : -1) : _impactOf(b).compareTo(_impactOf(a));
    });
  final Category? category = suggestion.suggestedCategory;
  return _Finding(
    kind: _assistantKinds[suggestion.kind]!,
    isLikelyError: suggestion.kind == SuggestionKind.danglingTransfer || suggestion.kind == SuggestionKind.cardPayment,
    impact: transactions.isEmpty ? 0 : _impactOf(transactions.first),
    details: <String, Object>{
      if (suggestion.subject.isNotEmpty) 'subject': suggestion.subject,
      if (category != null) 'usual_category': category.fieldName.value,
      if (suggestion.categories.isNotEmpty)
        'categories': suggestion.categories.map((Category c) => c.fieldName.value).toList(),
      if (suggestion.accounts.isNotEmpty)
        'accounts': suggestion.accounts.map((Account a) => a.fieldName.value).toList(),
    },
    transactions: transactions,
  );
}

/// Returns the statement gaps as one row per account, the most recent gaps first: since when it is not reconciled,
/// since when a card is not paid off (from which transaction), and the newest stretches with no transactions
/// downloaded, among the accounts of [data].
List<Map<String, Object>> _statementGapRows(Data data) {
  final Map<Account, List<StatementGap>> byAccount = groupBy(
    findStatementGapsOf(data, today: DateTime.now()),
    (StatementGap gap) => gap.account,
  );
  DateTime latestOf(List<StatementGap> gaps) =>
      gaps.map((StatementGap gap) => gap.to).reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b);
  final List<MapEntry<Account, List<StatementGap>>> accounts = byAccount.entries.toList()
    ..sort(
      (MapEntry<Account, List<StatementGap>> a, MapEntry<Account, List<StatementGap>> b) =>
          latestOf(b.value).compareTo(latestOf(a.value)),
    );
  return <Map<String, Object>>[
    for (final MapEntry<Account, List<StatementGap>> entry in accounts)
      <String, Object>{
        'account': entry.key.fieldName.value,
        'account_id': entry.key.uniqueId,
        for (final StatementGap gap in entry.value)
          ...switch (gap.kind) {
            StatementGapKind.notReconciled => <String, Object>{'not_reconciled_since': dateToString(gap.from)},
            StatementGapKind.notPaidOff => <String, Object>{
              'not_paid_off_since': dateToString(gap.from),
              'first_unpaid_transaction_id': gap.transaction.uniqueId,
            },
            // Listed together below, newest first
            StatementGapKind.noTransactions => const <String, Object>{},
          },
        if (_stretches(entry.value) case final List<String> stretches when stretches.isNotEmpty)
          'no_transactions_downloaded': stretches,
      },
  ];
}

/// Returns the newest [_maxStretchesPerAccount] stretches of [gaps] with no transactions downloaded, newest first.
List<String> _stretches(List<StatementGap> gaps) =>
    (gaps.where((StatementGap gap) => gap.kind == StatementGapKind.noTransactions).toList()
          ..sort((StatementGap a, StatementGap b) => b.to.compareTo(a.to)))
        .take(_maxStretchesPerAccount)
        .map(
          (StatementGap gap) =>
              '${dateToString(gap.from)} to ${dateToString(gap.to)} (${gap.missingStatements} statements)',
        )
        .toList();

/// True unless the payees of [a] and [b] clearly differ, so the two cannot be one entry recorded twice: both are
/// named, neither is a transfer (whose name is an account's), and they carry different reference numbers (two
/// securities, two payments) or share no word (two people).
bool _couldBeSameEntry(Transaction a, Transaction b) {
  final String payeeA = a.payeeName.toLowerCase();
  final String payeeB = b.payeeName.toLowerCase();
  if (a.isTransfer || b.isTransfer || payeeA.isEmpty || payeeB.isEmpty || payeeA == payeeB) {
    return true;
  }
  final Set<String> referencesA = _referencesOf(payeeA);
  final Set<String> referencesB = _referencesOf(payeeB);
  if (referencesA.isNotEmpty && referencesB.isNotEmpty && referencesA.intersection(referencesB).isEmpty) {
    return false;
  }
  return _wordsOf(payeeA).intersection(_wordsOf(payeeB)).isNotEmpty;
}

/// Returns the reference numbers in [payee] long enough to tell payees apart.
Set<String> _referencesOf(String payee) => _payeeReference
    .allMatches(payee)
    .map((Match m) => m.group(0)!)
    .where((String reference) => reference.length >= _minReferenceLength)
    .toSet();

/// Returns the words of [payee].
Set<String> _wordsOf(String payee) => _payeeWord.allMatches(payee).map((Match m) => m.group(0)!).toSet();

/// Returns the ids of the transactions of [findings].
Set<int> _idsOf(List<_Finding> findings) => <int>{
  for (final _Finding f in findings)
    for (final Transaction t in f.transactions) t.uniqueId,
};

/// Pairs up the transactions of [pool] with the same amount to the cent, at most [_maxDaysApart] days apart, not
/// both reconciled (a statement confirmed both), that [accept] takes; each transaction joins one pair at most, closest date first.
List<(Transaction, Transaction)> _sameAmountPairs(
  List<Transaction> pool,
  bool Function(Transaction a, Transaction b) accept,
) {
  final Map<int, List<Transaction>> byCents = <int, List<Transaction>>{};
  for (final Transaction t in pool) {
    final int cents = aiCentsOf(t);
    if (cents != 0) {
      (byCents[cents] ??= <Transaction>[]).add(t);
    }
  }
  final Set<int> used = <int>{};
  final List<(Transaction, Transaction)> pairs = <(Transaction, Transaction)>[];
  for (final List<Transaction> group in byCents.values) {
    sortOldestFirst(group);
    for (int i = 0; i < group.length; i++) {
      if (used.contains(group[i].uniqueId)) {
        continue;
      }
      for (int j = i + 1; j < group.length && _daysApart(group[i], group[j]) <= _maxDaysApart; j++) {
        if (!used.contains(group[j].uniqueId) &&
            !(_isReconciled(group[i]) && _isReconciled(group[j])) &&
            accept(group[i], group[j])) {
          used
            ..add(group[i].uniqueId)
            ..add(group[j].uniqueId);
          pairs.add((group[i], group[j]));
          break;
        }
      }
    }
  }
  return pairs;
}

/// Returns how far apart [a] and [b] are as a share of the larger, after conversion; above 1 when they have the
/// same sign, so they never match.
double _conversionGap(Transaction a, Transaction b) {
  final double valueA = a.getNormalizedAmount(a.fieldAmount.value.asDouble());
  final double valueB = b.getNormalizedAmount(b.fieldAmount.value.asDouble());
  final double larger = valueA.abs() > valueB.abs() ? valueA.abs() : valueB.abs();
  if (larger == 0 || valueA.sign == valueB.sign) {
    return double.infinity;
  }
  return (valueA + valueB).abs() / larger;
}

/// Returns the amount of [t], without sign, in the default currency.
double _impactOf(Transaction t) => t.getNormalizedAmount(t.fieldAmount.value.asDouble()).abs();

/// True when [t] matched a bank statement, which then confirms its amount and sign.
bool _isReconciled(Transaction t) => t.fieldStatus.value == TransactionStatus.reconciled;

/// Returns the number of calendar days between [a] and [b].
int _daysApart(Transaction a, Transaction b) => calendarDaysBetween(a.fieldDateTime.value!, b.fieldDateTime.value!);
