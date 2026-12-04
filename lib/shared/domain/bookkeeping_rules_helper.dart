import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';

const String _pathSeparator = ':';
const String _keySeparator = ':';
const String _transferArrow = ' → ';
const int _monthsPerYear = 12;
const double _zero = 0.0;
const double _half = 0.5;

/// A single amount at least this many typical months of income looks like buying or selling something, or a loan.
const double largeAmountInMonthsOfIncome = 4;

/// A payee seen in this many different years, in one category and direction, is a recurring obligation (taxes,
/// a yearly bonus, an annual premium), not a one-time purchase, sale or loan.
const int recurringPayeeYears = 3;

const int _unsetId = -1;
const int _hashSeed = 17;
const int _hashMultiplier = 31;
const int _hashMask = 0x7fffffff;

/// Runs every bookkeeping rule over the live transactions; warnings first, then the largest amounts.
List<BookkeepingSuggestion> findBookkeepingSuggestions() {
  final List<Transaction> live = Data().transactions.iterableList().toList();
  final List<BookkeepingSuggestion> transfers = findUnlinkedTransfers(live);
  // A transfer between two own accounts is reported once, as a transfer
  final Set<int> pairedIds = <int>{
    for (final BookkeepingSuggestion s in transfers)
      for (final Transaction t in s.transactions) t.uniqueId,
  };
  return <BookkeepingSuggestion>[...findWealthMovements(live, excludedIds: pairedIds), ...transfers]..sort(
    (BookkeepingSuggestion a, BookkeepingSuggestion b) =>
        a.severity != b.severity ? a.severity.index.compareTo(b.severity.index) : b.amount.compareTo(a.amount),
  );
}

/// Finds, per top-level category, the income and expense transactions of [live] large enough to be the purchase or
/// sale of something owned (a house, a car) or a loan, which belong in an asset or loan account as transfers.
///
/// "Large" is [largeAmountInMonthsOfIncome] times the median monthly income (or expenses when there is no income).
/// Transactions in [excludedIds], and those with a payee that recurs over [recurringPayeeYears] years in the same
/// category and direction, are skipped.
List<BookkeepingSuggestion> findWealthMovements(List<Transaction> live, {Set<int> excludedIds = const <int>{}}) {
  final double threshold = _largeAmountThreshold(live);
  if (threshold <= _zero) {
    return <BookkeepingSuggestion>[];
  }

  final Map<String, Set<int>> yearsByPayee = _yearsByPayeeCategoryAndDirection(live);
  final Map<String, List<Transaction>> byBranch = <String, List<Transaction>>{};
  for (final Transaction t in live) {
    final Category? category = t.category;
    if (t.isTransfer ||
        t.isSplit ||
        excludedIds.contains(t.uniqueId) ||
        category == null ||
        !_isIncomeOrExpense(category) ||
        _amountOf(t).abs() < threshold ||
        (yearsByPayee[_payeeKeyOf(t)]?.length ?? 0) >= recurringPayeeYears) {
      continue;
    }
    (byBranch[category.fieldName.value.split(_pathSeparator).first] ??= <Transaction>[]).add(t);
  }

  return <BookkeepingSuggestion>[
    for (final MapEntry<String, List<Transaction>> branch in byBranch.entries)
      _wealthMovement(branch.key, _byDate(branch.value)),
  ];
}

/// Finds the pairs of [live] transactions in two accounts that look like the two sides of one transfer but are
/// recorded separately, grouped by sending and receiving account.
List<BookkeepingSuggestion> findUnlinkedTransfers(List<Transaction> live) {
  final List<Transfer> pairs = findPotentialTransferPairs(
    eligibleTransactions: live
        .where((Transaction t) => isTransferMatchEligible(t, includeClosedAccounts: true))
        .toList(),
  );
  final Map<String, List<Transfer>> byAccounts = <String, List<Transfer>>{};
  for (final Transfer pair in pairs) {
    final Transaction sender = pair.source as Transaction;
    final Transaction receiver = pair.relatedTransaction as Transaction;
    (byAccounts['${sender.fieldAccountId.value}$_keySeparator${receiver.fieldAccountId.value}'] ??= <Transfer>[]).add(
      pair,
    );
  }

  return <BookkeepingSuggestion>[
    for (final List<Transfer> group in byAccounts.values) _unlinkedTransfers(group),
  ];
}

/// Turns each of [transactions] into a transfer to [account], as pending edits; nothing is saved.
void moveTransactionsToAccount(List<Transaction> transactions, Account account) {
  for (final Transaction t in transactions) {
    if (t.isTransfer || t.fieldAccountId.value == account.uniqueId) {
      continue;
    }
    t.stashValueBeforeEditing();
    Data().makeTransferLinkage(transactionSource: t, destinationAccount: account);
    Data().notifyMutationChanged(mutation: MutationType.changed, moneyObject: t, recalculateBalances: false);
  }
  Data().updateAll();
}

/// Links each of [pairs] as one transfer, as pending edits; returns how many were linked. Nothing is saved.
int linkTransferPairs(List<Transfer> pairs) {
  int linked = 0;
  for (final Transfer pair in pairs) {
    if (Data().convertDisconnectedTransactionsToTransfer(
      transaction: pair.source as Transaction,
      relatedTransaction: pair.relatedTransaction as Transaction,
    )) {
      linked++;
    }
  }
  return linked;
}

/// Adds an open account named [name] (made unique) of [type] in [currency], as a pending edit.
Account addAccountForSuggestion({required String name, required AccountType type, required String currency}) {
  return Data().accounts.addNewAccount(name)
    ..fieldType.value = type
    ..fieldCurrency.value = currency;
}

/// Builds the wealth-movement finding for the category branch [branch] from its large [transactions].
BookkeepingSuggestion _wealthMovement(String branch, List<Transaction> transactions) {
  final bool hasMoneyIn = transactions.any((Transaction t) => _amountOf(t) > _zero);
  final bool hasMoneyOut = transactions.any((Transaction t) => _amountOf(t) < _zero);
  return BookkeepingSuggestion(
    kind: SuggestionKind.wealthMovement,
    // Money both in and out of one category is the clearest sign: bought then sold, or borrowed then repaid
    severity: hasMoneyIn && hasMoneyOut ? SuggestionSeverity.warning : SuggestionSeverity.suggestion,
    key: _keyOf(SuggestionKind.wealthMovement, transactions),
    subject: branch,
    transactions: transactions,
    amount: _sumAbs(transactions),
    suggestedAccount: _matchingAccount(branch),
    // Starting with money in means it was borrowed
    suggestedAccountType: _amountOf(transactions.first) > _zero ? AccountType.loan : AccountType.asset,
  );
}

/// Builds the unlinked-transfer finding for [pairs], which all go from one account to another.
BookkeepingSuggestion _unlinkedTransfers(List<Transfer> pairs) {
  final List<Transaction> transactions = _byDate(<Transaction>[
    for (final Transfer pair in pairs) ...<Transaction>[
      pair.source as Transaction,
      pair.relatedTransaction as Transaction,
    ],
  ]);
  final Transaction sender = pairs.first.source as Transaction;
  final Transaction receiver = pairs.first.relatedTransaction as Transaction;
  return BookkeepingSuggestion(
    kind: SuggestionKind.unlinkedTransfer,
    severity: SuggestionSeverity.suggestion,
    key: _keyOf(SuggestionKind.unlinkedTransfer, transactions),
    subject: '${sender.accountName}$_transferArrow${receiver.accountName}',
    transactions: transactions,
    amount: _sumAbs(transactions) * _half,
    pairs: pairs,
  );
}

/// Returns, for each payee, category and direction of the categorized transactions of [live], the years it occurs in.
Map<String, Set<int>> _yearsByPayeeCategoryAndDirection(List<Transaction> live) {
  final Map<String, Set<int>> years = <String, Set<int>>{};
  for (final Transaction t in live) {
    final DateTime? date = t.fieldDateTime.value;
    final String? key = _payeeKeyOf(t);
    if (t.isTransfer || date == null || key == null) {
      continue;
    }
    (years[key] ??= <int>{}).add(date.year);
  }
  return years;
}

/// Returns the payee, category and direction of [t] as one key; null without a payee or a category.
String? _payeeKeyOf(Transaction t) {
  if (t.fieldPayee.value == _unsetId || t.fieldCategoryId.value == _unsetId) {
    return null;
  }
  return '${t.fieldPayee.value}$_keySeparator${t.fieldCategoryId.value}$_keySeparator${_amountOf(t) > _zero}';
}

/// Returns the amount from which a single transaction counts as large; 0 when there is nothing to compare with.
double _largeAmountThreshold(List<Transaction> live) {
  final Map<int, double> incomeByMonth = <int, double>{};
  final Map<int, double> expenseByMonth = <int, double>{};
  for (final Transaction t in live) {
    final Category? category = t.category;
    final DateTime? date = t.fieldDateTime.value;
    if (t.isTransfer || category == null || date == null) {
      continue;
    }
    final int month = date.year * _monthsPerYear + date.month;
    final double amount = _amountOf(t);
    if (category.isIncome && amount > _zero) {
      incomeByMonth[month] = (incomeByMonth[month] ?? _zero) + amount;
    } else if (category.isExpense && amount < _zero) {
      expenseByMonth[month] = (expenseByMonth[month] ?? _zero) - amount;
    }
  }
  final double typicalMonth = _median(incomeByMonth.values) ?? _median(expenseByMonth.values) ?? _zero;
  return typicalMonth * largeAmountInMonthsOfIncome;
}

/// Returns an asset or loan account whose name contains [branch], or that [branch] contains; null when none.
Account? _matchingAccount(String branch) {
  final String wanted = branch.toLowerCase();
  for (final Account account in Data().accounts.iterableList()) {
    final String name = account.fieldName.value.toLowerCase();
    final AccountType type = account.fieldType.value;
    if ((type == AccountType.asset || type == AccountType.loan) &&
        name.isNotEmpty &&
        (name.contains(wanted) || wanted.contains(name))) {
      return account;
    }
  }
  return null;
}

/// True for the category types that count as income or expense in reports.
bool _isIncomeOrExpense(Category category) =>
    category.isIncome || category.isExpense || category.fieldType.value == CategoryType.saving;

/// Returns a key that stays the same as long as the rule [kind] finds the same [transactions].
String _keyOf(SuggestionKind kind, List<Transaction> transactions) {
  final List<int> ids = transactions.map((Transaction t) => t.uniqueId).toList()..sort();
  final int hash = ids.fold(_hashSeed, (int h, int id) => (h * _hashMultiplier + id) & _hashMask);
  return '${kind.name}$_keySeparator${ids.length}$_keySeparator$hash';
}

/// Returns the median of [values], or null when there are none.
double? _median(Iterable<double> values) {
  if (values.isEmpty) {
    return null;
  }
  final List<double> sorted = values.toList()..sort();
  final int middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) * _half;
}

/// Returns [transactions] oldest first.
List<Transaction> _byDate(List<Transaction> transactions) => transactions
  ..sort(
    (Transaction a, Transaction b) =>
        (a.fieldDateTime.value ?? DateTime(0)).compareTo(b.fieldDateTime.value ?? DateTime(0)),
  );

/// Sums the absolute amounts of [transactions].
double _sumAbs(List<Transaction> transactions) =>
    transactions.fold(_zero, (double total, Transaction t) => total + _amountOf(t).abs());

/// Returns the signed amount of [t].
double _amountOf(Transaction t) => t.fieldAmount.value.asDouble();
