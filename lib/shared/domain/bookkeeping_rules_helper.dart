import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/statistics_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/card_statement_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/shared/domain/transfer_destination_rules_helper.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/domain/transfer_linkage_service.dart';

const String _pathSeparator = ':';
const double _zero = 0.0;
const double _half = 0.5;

/// A single amount at least this many typical months of income looks like buying or selling something, or a loan.
const double largeAmountInMonthsOfIncome = 4;

/// A payee seen in this many different years, in one category and direction, is a recurring obligation (taxes,
/// a yearly bonus, an annual premium), not a one-time purchase, sale or loan.
const int recurringPayeeYears = 3;

/// Most days apart a transaction and its copy are dated: a later download may date a charge by when it posted.
const int duplicateImportMaxDays = 7;

/// Most days after a card's last transaction that the card replacing it makes its first payment.
const int cardReplacementDays = 120;

/// Cents in a currency unit: a sum of many amounts is rounded to them.
const double _centsPerUnit = 100;

/// Runs every bookkeeping rule over the live transactions of [data] ([Transaction.isLive]); warnings first, then the largest amounts.
List<BookkeepingSuggestion> findBookkeepingSuggestions(DataAbstract data) {
  final List<Transaction> all = data.getTransactions().where((Transaction t) => t.isLive).toList();
  final List<BookkeepingSuggestion> duplicates = findDuplicateImports(all);
  // A copy is reported once, as a copy, and left out of the balances the other rules compute
  final Set<int> copyIds = _idsOf(duplicates);
  final List<Transaction> live = all.where((Transaction t) => !copyIds.contains(t.uniqueId)).toList();
  final List<BookkeepingSuggestion> transfers = findUnlinkedTransfers(live);
  // A transfer between two own accounts is reported once, as a transfer
  final Set<int> pairedIds = _idsOf(transfers);
  final List<BookkeepingSuggestion> cardPayments = findMissedCardPayments(live, data, excludedIds: pairedIds);
  // A payment that pays a card's balance is reported once, for that card
  final Set<int> cardPaymentIds = _idsOf(cardPayments);
  final List<BookkeepingSuggestion> usualTransfers = findUsualTransfers(
    live,
    excludedIds: <int>{...pairedIds, ...cardPaymentIds},
  );
  return <BookkeepingSuggestion>[
    ...duplicates,
    ...findWealthMovements(live, data, excludedIds: <int>{...pairedIds, ..._idsOf(usualTransfers)}),
    ...transfers,
    ...cardPayments,
    ...findCardBalanceTransfers(live, data),
    ...usualTransfers,
    ...findMisdirectedTransfers(live),
    // A missed transfer is reported once, as a transfer
    ...findUncategorizedWithKnownCategory(
      live,
      data,
      excludedIds: <int>{...pairedIds, ...cardPaymentIds, ..._idsOf(usualTransfers)},
    ),
    ...findParentlessCategories(live, data),
    ...findUntypedCategories(live, data),
    ...findDanglingTransfers(data),
  ]..sort(
    (BookkeepingSuggestion a, BookkeepingSuggestion b) =>
        a.severity != b.severity ? a.severity.index.compareTo(b.severity.index) : b.amount.compareTo(a.amount),
  );
}

/// Finds, per top-level category, the income and expense transactions of [live] large enough to be the purchase or
/// sale of something owned (a house, a car) or a loan, which belong in an asset or loan account as transfers.
///
/// "Large" is [largeAmountInMonthsOfIncome] times the median monthly income (or expenses when there is no income).
/// Transactions in [excludedIds], and those with a payee that recurs over [recurringPayeeYears] years in the same
/// category and direction, are skipped. The suggested account is looked up in [data].
List<BookkeepingSuggestion> findWealthMovements(
  List<Transaction> live,
  DataAbstract data, {
  Set<int> excludedIds = const <int>{},
}) {
  final double threshold = _largeAmountThreshold(live);
  if (threshold <= _zero) {
    return <BookkeepingSuggestion>[];
  }

  final Map<String, Set<int>> yearsByPayee = _yearsByPayeeCategoryAndDirection(live);
  final Map<String, List<Transaction>> byBranch = groupBy(
    live.where(
      (Transaction t) =>
          !t.isTransfer &&
          !t.isSplit &&
          !excludedIds.contains(t.uniqueId) &&
          t.category != null &&
          _isIncomeOrExpense(t.category!) &&
          t.amount.abs() >= threshold &&
          (yearsByPayee[_payeeKeyOf(t)]?.length ?? 0) < recurringPayeeYears,
    ),
    (Transaction t) => t.category!.fieldName.value.split(_pathSeparator).first,
  );

  return <BookkeepingSuggestion>[
    for (final MapEntry<String, List<Transaction>> branch in byBranch.entries)
      _wealthMovement(branch.key, sortOldestFirst(branch.value), data),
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
  final Map<String, List<Transfer>> byAccounts = groupBy(
    pairs,
    (Transfer pair) =>
        '${pair.source!.fieldAccountId.value}$suggestionKeySeparator${pair.relatedTransaction!.fieldAccountId.value}',
  );

  return <BookkeepingSuggestion>[
    for (final List<Transfer> group in byAccounts.values) _unlinkedTransfers(group),
  ];
}

/// Finds, for each credit account of [data], the uncategorized payments of [live] from its other accounts in the same
/// currency that each pay off the card's balance, as an automatic payment of the full statement does: the payment
/// equals the card's balance on a day of the [creditCardLookbackDays] before it, and the card holds no payment of
/// that amount since. Payments are matched oldest first, each one found counting toward the balances after it, so one
/// missing payment does not hide the next. A payment matching two cards is left out, and so are those in
/// [excludedIds].
List<BookkeepingSuggestion> findMissedCardPayments(
  List<Transaction> live,
  DataAbstract data, {
  Set<int> excludedIds = const <int>{},
}) {
  final List<Transaction> candidates = sortOldestFirst(
    live
        .where(
          (Transaction t) =>
              !t.isTransfer &&
              !t.isSplit &&
              !excludedIds.contains(t.uniqueId) &&
              t.fieldCategoryId.value == unsetId &&
              t.amount < _zero &&
              t.fieldDateTime.value != null &&
              t.instanceOfAccount != null &&
              !t.instanceOfAccount!.isCreditAccount,
        )
        .toList(),
  );
  final Map<int, List<Transaction>> byAccount = datedByAccount(live);
  final Map<Account, List<Transaction>> paymentsByCard = <Account, List<Transaction>>{
    for (final Account card in data.getAccounts().where((Account a) => a.isCreditAccount))
      card: _paymentsOf(
        byAccount[card.uniqueId] ?? const <Transaction>[],
        candidates.where((Transaction t) => t.currency == card.getAccountCurrencyAsText()).toList(),
      ),
  };
  final Map<int, int> cardsPerPayment = countBy(
    paymentsByCard.values.expand((List<Transaction> payments) => payments),
    (Transaction t) => t.uniqueId,
  );
  return <BookkeepingSuggestion>[
    for (final MapEntry<Account, List<Transaction>> entry in paymentsByCard.entries)
      if (entry.value.where((Transaction t) => cardsPerPayment[t.uniqueId] == 1).toList()
          case final List<Transaction> payments when payments.isNotEmpty)
        BookkeepingSuggestion.forTransactions(
          kind: SuggestionKind.cardPayment,
          severity: SuggestionSeverity.warning,
          subject: entry.key.fieldName.value,
          transactions: payments,
          accounts: <Account>[entry.key],
          suggestedAccount: entry.key,
        ),
  ];
}

/// Returns the [candidates] (oldest first) that each pay off the balance of the card whose dated transactions,
/// oldest first, are [charges]: a candidate equals the balance on a row of its statement window
/// ([statementWindowOf]), counting the candidates already found, and no payment of that amount reached the card
/// between that row and [paymentSettleDays] after the candidate.
List<Transaction> _paymentsOf(List<Transaction> charges, List<Transaction> candidates) {
  if (charges.isEmpty || candidates.isEmpty) {
    return <Transaction>[];
  }
  // The card's balance after each of its transactions, as its running balance shows it
  final List<double> balances = runningBalancesOf(charges);
  final List<Transaction> found = <Transaction>[];
  for (final Transaction payment in candidates) {
    final int close = indexOfBalanceInWindow(charges, payment, (int i) {
      final DateTime day = charges[i].fieldDateTime.value!;
      // The balance as it would be with the payments found so far recorded on the card
      final double paidSoFar = found
          .where((Transaction f) => !f.fieldDateTime.value!.isAfter(day))
          .fold(_zero, (double sum, Transaction f) => sum - f.amount);
      return isConsideredZero(balances[i] + paidSoFar - payment.amount);
    });
    // A payment of that amount already on the card, by the time this one is made: this one is a duplicate
    if (close != -1 &&
        !hasReceivedAmount(
          charges.skip(close + 1),
          -payment.amount,
          from: charges[close].fieldDateTime.value!,
          to: calendarDayUtc(payment.fieldDateTime.value!).add(const Duration(days: paymentSettleDays)),
        )) {
      found.add(payment);
    }
  }
  return found;
}

/// Finds, for each credit account of [data], a balance left owing that moved to the card replacing it without a
/// transfer recording it: another card in the same currency makes, within [cardReplacementDays] after the last
/// transaction of the first, a payment that pays its own balance plus the one left owing. The transfer is to be
/// recorded on the first day the new card was used after the old one.
List<BookkeepingSuggestion> findCardBalanceTransfers(List<Transaction> live, DataAbstract data) {
  final Map<int, List<Transaction>> byAccount = datedByAccount(live);
  final List<Account> cards = data.getAccounts().where((Account a) => a.isCreditAccount).toList();
  final List<BookkeepingSuggestion> found = <BookkeepingSuggestion>[];
  for (final Account card in cards) {
    final List<Transaction> rows = byAccount[card.uniqueId] ?? const <Transaction>[];
    final double leftover = rows.fold(_zero, (double sum, Transaction t) => sum + t.amount);
    if (rows.isEmpty || isConsideredZero(leftover)) {
      continue;
    }
    for (final Account next in cards) {
      if (next == card || next.getAccountCurrencyAsText() != card.getAccountCurrencyAsText()) {
        continue;
      }
      final ({Transaction payment, DateTime date})? match = _replacementPayment(
        byAccount[next.uniqueId] ?? const <Transaction>[],
        rows.last.fieldDateTime.value!,
        leftover,
      );
      if (match != null) {
        found.add(
          BookkeepingSuggestion(
            kind: SuggestionKind.cardBalanceTransfer,
            severity: SuggestionSeverity.warning,
            key: suggestionKeyOfIds(SuggestionKind.cardBalanceTransfer, <int>[card.uniqueId, match.payment.uniqueId]),
            subject: '${card.fieldName.value}${SharedStrings.arrow}${next.fieldName.value}',
            transactions: <Transaction>[match.payment],
            amount: leftover.abs(),
            accounts: <Account>[card, next],
            suggestedAccount: next,
            transfer: (date: match.date, amount: -(leftover * _centsPerUnit).round() / _centsPerUnit),
          ),
        );
        break;
      }
    }
  }
  return found;
}

/// Returns the payment among [rows] (oldest first, the transactions of a card) that pays the card's balance plus
/// [leftover], the balance another card was left with after its last transaction on [lastUsed], with the first day
/// the card was used after that; null when none does. The payment is made within [cardReplacementDays] after
/// [lastUsed] and matches the balance on a row since then of its statement window ([statementWindowOf]). Any money
/// in counts as a payment, not only a transfer ([isCardPayment]): the new card's payments are often downloaded
/// without the bank side they came from.
({Transaction payment, DateTime date})? _replacementPayment(
  List<Transaction> rows,
  DateTime lastUsed,
  double leftover,
) {
  final int firstNew = rows.indexWhere((Transaction t) => t.fieldDateTime.value!.isAfter(lastUsed));
  if (firstNew == -1) {
    return null;
  }
  final DateTime latest = lastUsed.add(const Duration(days: cardReplacementDays));
  final List<double> balances = runningBalancesOf(rows);
  for (int j = firstNew; j < rows.length && !rows[j].fieldDateTime.value!.isAfter(latest); j++) {
    final Transaction payment = rows[j];
    if (payment.amount > _zero &&
        indexOfBalanceInWindow(
              rows,
              payment,
              (int i) => isConsideredZero(balances[i] + leftover + payment.amount),
              first: firstNew,
            ) !=
            -1) {
      return (payment: payment, date: rows[firstNew].fieldDateTime.value!);
    }
  }
  return null;
}

/// Finds the transactions of [live] imported twice, grouped by account: each copy has the bank id (FITID, not one the
/// importers made up: [bankFitidOf]) and the amount of an earlier import of its account, dated at most
/// [duplicateImportMaxDays] apart. Reconciled
/// transactions, which a statement agreed with, are never copies or originals; nor are transfers and splits copies.
/// The first imported of each is the original, the others its copies.
List<BookkeepingSuggestion> findDuplicateImports(List<Transaction> live) {
  final Map<String, List<Transaction>> byBankId = groupBy(
    live.where(
      (Transaction t) =>
          bankFitidOf(t.fieldFitid.value).isNotEmpty &&
          t.fieldDateTime.value != null &&
          t.fieldStatus.value != TransactionStatus.reconciled,
    ),
    (Transaction t) => '${t.fieldAccountId.value}$suggestionKeySeparator${bankFitidOf(t.fieldFitid.value)}',
  );
  final Map<Account, List<Transaction>> copiesByAccount = <Account, List<Transaction>>{};
  for (final List<Transaction> imports in byBankId.values) {
    imports.sort((Transaction a, Transaction b) => a.uniqueId.compareTo(b.uniqueId));
    final Transaction original = imports.first;
    for (final Transaction t in imports.skip(1)) {
      if (!t.isTransfer &&
          !t.isSplit &&
          t.instanceOfAccount != null &&
          isConsideredZero(t.amount - original.amount) &&
          calendarDaysBetween(t.fieldDateTime.value!, original.fieldDateTime.value!) <= duplicateImportMaxDays) {
        (copiesByAccount[t.instanceOfAccount!] ??= <Transaction>[]).add(t);
      }
    }
  }
  return <BookkeepingSuggestion>[
    for (final MapEntry<Account, List<Transaction>> entry in copiesByAccount.entries)
      BookkeepingSuggestion.forTransactions(
        kind: SuggestionKind.duplicateImport,
        severity: SuggestionSeverity.warning,
        subject: entry.key.fieldName.value,
        transactions: entry.value,
        accounts: <Account>[entry.key],
      ),
  ];
}

/// Finds the uncategorized [live] transactions whose payee usually has a category, grouped by that category of
/// [data]. Transactions in [excludedIds] are skipped.
List<BookkeepingSuggestion> findUncategorizedWithKnownCategory(
  List<Transaction> live,
  DataAbstract data, {
  Set<int> excludedIds = const <int>{},
}) {
  final Map<int, List<Transaction>> byCategory = groupBy(
    live.where(
      (Transaction t) =>
          !t.isTransfer &&
          !t.isSplit &&
          !excludedIds.contains(t.uniqueId) &&
          t.fieldCategoryId.value == unsetId &&
          t.possibleMatchingCategoryId != unsetId,
    ),
    (Transaction t) => t.possibleMatchingCategoryId,
  );
  return <BookkeepingSuggestion>[
    for (final MapEntry<int, List<Transaction>> group in byCategory.entries)
      if (data.getCategory(group.key) case final Category category)
        BookkeepingSuggestion.forTransactions(
          kind: SuggestionKind.uncategorized,
          severity: SuggestionSeverity.suggestion,
          subject: category.fieldName.value,
          transactions: group.value,
          suggestedCategory: category,
        ),
  ];
}

/// Finds the top-level categories of [data] named with a full path, such as `House:Bills`, which reports then count
/// as separate top-level categories; the [live] transactions using them come along for review.
List<BookkeepingSuggestion> findParentlessCategories(List<Transaction> live, DataAbstract data) {
  final List<Category> parentless = data
      .getCategories()
      .where((Category c) => c.fieldParentId.value == unsetId && c.fieldName.value.contains(_pathSeparator))
      .toList();
  return _categoriesFinding(SuggestionKind.parentlessCategory, SuggestionSeverity.suggestion, parentless, live);
}

/// Finds the categories typed neither income nor expense that [live] transactions use, which income and expense
/// reports leave out. Each gets the type of its parent, or else income when its money mostly comes in. Categories
/// are looked up in [data].
List<BookkeepingSuggestion> findUntypedCategories(List<Transaction> live, DataAbstract data) {
  final Map<int, double> netByCategory = sumBy(
    live.where(
      (Transaction t) =>
          !t.isTransfer &&
          !t.isSplit &&
          t.category?.fieldType.value == CategoryType.none &&
          !data.isSplitCategoryId(t.fieldCategoryId.value),
    ),
    (Transaction t) => t.fieldCategoryId.value,
    (Transaction t) => t.amount,
  );
  final List<Category> untyped = <Category>[
    for (final int id in netByCategory.keys)
      if (data.getCategory(id) case final Category category) category,
  ];
  final Map<int, CategoryType> types = <int, CategoryType>{
    for (final Category category in untyped)
      category.uniqueId: switch (category.parentCategory?.fieldType.value) {
        final CategoryType parentType? when parentType != CategoryType.none => parentType,
        _ => netByCategory[category.uniqueId]! > _zero ? CategoryType.income : CategoryType.expense,
      },
  };
  return _categoriesFinding(SuggestionKind.untypedCategory, SuggestionSeverity.warning, untyped, live, types: types);
}

/// Finds the transfers of [data] whose other side is missing or points elsewhere.
List<BookkeepingSuggestion> findDanglingTransfers(DataAbstract data) {
  final List<Transaction> dangling = data.getDanglingTransfers().toList();
  if (dangling.isEmpty) {
    return <BookkeepingSuggestion>[];
  }
  return <BookkeepingSuggestion>[
    BookkeepingSuggestion.forTransactions(
      kind: SuggestionKind.danglingTransfer,
      severity: SuggestionSeverity.warning,
      subject: '',
      transactions: dangling,
    ),
  ];
}

/// Gives each of [transactions] [category], as pending edits recorded in [data]; nothing is saved.
void applyCategory(List<Transaction> transactions, Category category, DataAbstract data) {
  for (final Transaction t in transactions) {
    Transaction.changeCategory(t, category.uniqueId, rebalance: false);
  }
  data.updateAll();
}

/// Attaches each of [categories] under the parent its full name names, creating missing parents with its type,
/// as pending edits recorded in [data]; nothing is saved.
void attachToParents(List<Category> categories, DataAbstract data) {
  for (final Category category in categories) {
    final List<String> path = category.fieldName.value.split(_pathSeparator);
    final Category parent = data.ensureCategoryExists(
      name: path.take(path.length - 1).join(_pathSeparator),
      overrideTypeOfParent: category.fieldType.value,
    );
    data.reparentCategory(category, parent);
    data.notifyMutationChanged(mutation: MutationType.changed, moneyObject: category, recalculateBalances: false);
  }
  data.updateAll();
}

/// Gives each of [categories] its type from [types], keyed by category id, as pending edits recorded in [data];
/// nothing is saved.
void applyCategoryTypes(List<Category> categories, Map<int, CategoryType> types, DataAbstract data) {
  for (final Category category in categories) {
    final CategoryType? type = types[category.uniqueId];
    if (type != null) {
      category.recordEdit(() => category.fieldType.value = type);
    }
  }
  data.updateAll();
}

/// Turns each of [transactions] from a broken transfer into a regular transaction, keeping its amount, as pending
/// edits recorded in [data]; nothing is saved.
void makeRegularTransactions(List<Transaction> transactions, DataAbstract data) {
  for (final Transaction t in transactions) {
    t.recordEdit(() => data.unlinkTransfer(t));
  }
  data.updateAll();
}

/// Returns the transaction of [account] in [data] that is already the other side of [t], recorded within
/// [paymentSettleDays] of it but not linked, or null when [account] holds none.
Transaction? findOtherSideOf(Transaction t, Account account, DataAbstract data) =>
    findReusableCounterpart(data.getTransactions(), t, account.uniqueId, maxDays: paymentSettleDays);

/// Turns each of [transactions] into a transfer to [account], as pending edits recorded in [data]: linked to the
/// other side [account] already holds ([findOtherSideOf]), else to one added there. Returns how many were moved (those
/// already transfers or already in [account] are skipped). Each takes the category its earlier transfers had
/// ([usualTransferCategoryIdOf]), and so does its other side unless it already has one. Nothing is saved.
int moveTransactionsToAccount(List<Transaction> transactions, Account account, DataAbstract data) {
  // Told before any is moved, so those moved first do not count as earlier transfers
  final List<Transaction> live = data.getTransactions().toList();
  final Map<Transaction, int?> categoryIds = <Transaction, int?>{
    for (final Transaction t in transactions) t: usualTransferCategoryIdOf(t, account, live),
  };
  int moved = 0;
  for (final Transaction t in transactions) {
    if (t.isTransfer || t.fieldAccountId.value == account.uniqueId) {
      continue;
    }
    final Transaction? other = findOtherSideOf(t, account, data);
    final int? categoryId = categoryIds[t];
    if (categoryId != null) {
      Transaction.changeCategory(t, categoryId, rebalance: false);
      if (other != null && !other.isSplit && other.fieldCategoryId.value == unsetId) {
        Transaction.changeCategory(other, categoryId, rebalance: false);
      }
    }
    if (other == null || !data.convertDisconnectedTransactionsToTransfer(transaction: t, relatedTransaction: other)) {
      t.recordEdit(() => data.makeTransferLinkage(transactionSource: t, destinationAccount: account));
    }
    moved++;
  }
  data.updateAll();
  return moved;
}

/// Deletes [transactions], as pending edits recorded in [data]; nothing is saved.
void deleteTransactions(List<Transaction> transactions, DataAbstract data) => data.deleteItems(transactions);

/// Records in [data], as pending edits, a transfer of [amount] into [account] from [from] on [date], [amount] being
/// negative for money going out; returns the transaction made in [account]. Nothing is saved.
Transaction addTransfer({
  required Account account,
  required Account from,
  required double amount,
  required DateTime date,
  required DataAbstract data,
}) {
  final Transaction transfer = Transaction(date: date, accountId: account.uniqueId, data: data);
  transfer.fieldAmount.value.setAmount(amount);
  data.appendNewTransaction(transfer, fireNotification: false);
  data.makeTransferLinkage(transactionSource: transfer, destinationAccount: from);
  data.updateAll();
  return transfer;
}

/// Links each of [pairs] as one transfer, as pending edits recorded in [data]; returns how many were linked.
/// Nothing is saved.
int linkTransferPairs(List<Transfer> pairs, DataAbstract data) {
  int linked = 0;
  for (final Transfer pair in pairs) {
    if (data.convertDisconnectedTransactionsToTransfer(
      transaction: pair.source!,
      relatedTransaction: pair.relatedTransaction!,
    )) {
      linked++;
    }
  }
  return linked;
}

/// Adds an open account named [name] (made unique) of [type] in [currency] to [data], as a pending edit.
Account addAccountForSuggestion(
  DataAbstract data, {
  required String name,
  required AccountType type,
  required String currency,
}) {
  return data.addNewAccount(name)
    ..fieldType.value = type
    ..fieldCurrency.value = currency;
}

/// Builds one finding of [kind] for [categories], with the [live] transactions using them; none when empty.
List<BookkeepingSuggestion> _categoriesFinding(
  SuggestionKind kind,
  SuggestionSeverity severity,
  List<Category> categories,
  List<Transaction> live, {
  Map<int, CategoryType> types = const <int, CategoryType>{},
}) {
  if (categories.isEmpty) {
    return <BookkeepingSuggestion>[];
  }
  final Set<int> ids = categories.map((Category c) => c.uniqueId).toSet();
  final List<Transaction> transactions = sortOldestFirst(
    live.where((Transaction t) => ids.contains(t.fieldCategoryId.value)).toList(),
  );
  return <BookkeepingSuggestion>[
    BookkeepingSuggestion(
      kind: kind,
      severity: severity,
      // The key follows the categories, which stay the same while their transactions come and go
      key: suggestionKeyOfIds(kind, ids),
      subject: '',
      transactions: transactions,
      amount: sumOfAbsoluteAmounts(transactions),
      categories: categories..sort((Category a, Category b) => a.fieldName.value.compareTo(b.fieldName.value)),
      suggestedTypes: types,
    ),
  ];
}

/// Builds the wealth-movement finding for the category branch [branch] from its large [transactions], suggesting a
/// matching account of [data].
BookkeepingSuggestion _wealthMovement(String branch, List<Transaction> transactions, DataAbstract data) {
  final bool hasMoneyIn = transactions.any((Transaction t) => t.amount > _zero);
  final bool hasMoneyOut = transactions.any((Transaction t) => t.amount < _zero);
  return BookkeepingSuggestion.forTransactions(
    kind: SuggestionKind.wealthMovement,
    // Money both in and out of one category is the clearest sign: bought then sold, or borrowed then repaid
    severity: hasMoneyIn && hasMoneyOut ? SuggestionSeverity.warning : SuggestionSeverity.suggestion,
    subject: branch,
    transactions: transactions,
    suggestedAccount: _matchingAccount(branch, data),
    // Starting with money in means it was borrowed
    suggestedAccountType: transactions.first.amount > _zero ? AccountType.loan : AccountType.asset,
  );
}

/// Builds the unlinked-transfer finding for [pairs], which all go from one account to another; the pairs are
/// sorted oldest first.
BookkeepingSuggestion _unlinkedTransfers(List<Transfer> pairs) {
  pairs.sort((Transfer a, Transfer b) => _pairDate(a).compareTo(_pairDate(b)));
  final List<Transaction> transactions = sortOldestFirst(<Transaction>[
    for (final Transfer pair in pairs) ...<Transaction>[
      pair.source!,
      pair.relatedTransaction!,
    ],
  ]);
  final Transaction sender = pairs.first.source!;
  final Transaction receiver = pairs.first.relatedTransaction!;
  return BookkeepingSuggestion(
    kind: SuggestionKind.unlinkedTransfer,
    severity: SuggestionSeverity.suggestion,
    key: suggestionKeyOf(SuggestionKind.unlinkedTransfer, transactions),
    subject: '${sender.accountName}${SharedStrings.arrow}${receiver.accountName}',
    transactions: transactions,
    amount: sumOfAbsoluteAmounts(transactions) * _half,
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
  if (t.fieldPayee.value == unsetId || t.fieldCategoryId.value == unsetId) {
    return null;
  }
  return '${t.fieldPayee.value}$suggestionKeySeparator${t.fieldCategoryId.value}'
      '$suggestionKeySeparator${t.amount > _zero}';
}

/// Returns the amount from which a single transaction counts as large; 0 when there is nothing to compare with.
double _largeAmountThreshold(List<Transaction> live) => typicalMonthlyAmount(live) * largeAmountInMonthsOfIncome;

/// Returns the median monthly income of [live], or the median monthly expenses when there is no income; 0 when
/// there is neither.
double typicalMonthlyAmount(List<Transaction> live) {
  final Iterable<Transaction> dated = live.where(
    (Transaction t) => !t.isTransfer && t.category != null && t.fieldDateTime.value != null,
  );
  int monthOf(Transaction t) => monthIndexOf(t.fieldDateTime.value!);
  final Map<int, double> incomeByMonth = sumBy(
    dated.where((Transaction t) => t.category!.isIncome && t.amount > _zero),
    monthOf,
    (Transaction t) => t.amount,
  );
  final Map<int, double> expenseByMonth = sumBy(
    dated.where((Transaction t) => t.category!.isExpense && t.amount < _zero),
    monthOf,
    (Transaction t) => -t.amount,
  );
  return median(incomeByMonth.values) ?? median(expenseByMonth.values) ?? _zero;
}

/// Returns an asset or loan account of [data] whose name contains [branch], or that [branch] contains; null when none.
Account? _matchingAccount(String branch, DataAbstract data) {
  final String wanted = branch.toLowerCase();
  for (final Account account in data.getAccounts()) {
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

/// Returns the ids of the transactions of [suggestions].
Set<int> _idsOf(List<BookkeepingSuggestion> suggestions) => <int>{
  for (final BookkeepingSuggestion s in suggestions)
    for (final Transaction t in s.transactions) t.uniqueId,
};

/// Returns the date of the earlier side of [pair].
DateTime _pairDate(Transfer pair) =>
    sortOldestFirst(<Transaction>[pair.source!, pair.relatedTransaction!]).first.fieldDateTime.value ?? DateTime(0);
