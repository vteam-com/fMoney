import 'dart:collection';

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/card_statement_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_conflicts_helper.dart';

const double _zero = 0.0;

/// Decimals of an amount compared to the cent.
const int _amountDecimals = 2;

/// Fewest transfers recorded with one payee or memo before its uncategorized transactions look like missed transfers.
const int usualTransferMinCount = 3;

/// Payments of one payee or memo made the same day to two accounts: one bill each.
const int _billsOfOneDay = 2;

/// Most days a card statement spans, from its first charge to its last.
const int _statementMaxDays = 45;

/// Fewest days from the first charge to the last of a statement told by splitting a day: over a shorter run, a sum that
/// fits is too likely a coincidence.
const int _splitStatementMinDays = 14;

/// A payment [t] whose payee or memo [text] was usually recorded as one of [transfers], to the
/// [ranked] accounts (most used first), with the [account] the evidence tells it goes to, if any.
typedef _FlaggedPayment = ({
  Transaction t,
  String text,
  List<Transaction> transfers,
  List<Account> ranked,
  Account? account,
});

/// Finds the regular transactions of [live] whose payee or memo was usually recorded as a transfer: at least
/// [usualTransferMinCount] times, and more often than in a category. The payee tells first: when it was mostly
/// categorized, the memo is not looked at, as a bank gives many payees the same one. Only transfers to another account
/// in the same currency count; transactions with no such account are skipped, and so are those in [excludedIds].
///
/// A category given, or a payee mostly categorized, takes stronger evidence to doubt: the transaction must repeat the
/// payee and the exact amount of that many transfers of its own account, as a monthly payment does.
///
/// The records of the accounts must leave room for the transfer ([TransferConflicts]): a transaction that copies a
/// transfer already recorded with one of the accounts is skipped, and an account whose records rule the transaction
/// out is not offered; when none is left, the transaction is skipped.
///
/// When the transfers went to several accounts, each transaction goes to the one the evidence tells
/// ([_evidenceAccountOf]); failing that, a payment alone unexplained on its day goes to the one account the other
/// payments of that day left, payments of one payee or memo made the same day going to different accounts, or else
/// where the dates tell ([_dateAccountOf]) among those left. Each finding groups the transactions of one payee or memo
/// going to one account, which it suggests, listed first among the accounts the transfers went to; those whose
/// account cannot be told are grouped apart, with the accounts most used first and none suggested.
List<BookkeepingSuggestion> findUsualTransfers(List<Transaction> live, {Set<int> excludedIds = const <int>{}}) {
  final Map<String, List<Transaction>> transfersByText = <String, List<Transaction>>{};
  for (final Transaction t in live.where((Transaction t) => t.isTransfer && t.relatedAccount != null)) {
    for (final String text in bookkeepingTextsOf(t)) {
      (transfersByText[text] ??= <Transaction>[]).add(t);
    }
  }
  final Map<String, int> categorizedByText = countBy(
    live.where((Transaction t) => !t.isTransfer && t.fieldCategoryId.value != unsetId).expand(bookkeepingTextsOf),
    (String text) => text,
  );
  final Map<int, List<Transaction>> regularByAccount = datedByAccount(live, regularOnly: true);
  final TransferConflicts records = TransferConflicts(live);

  /// Returns the payee or memo of [t] usually recorded as a transfer, with its transfers to another account in [t]'s
  /// currency, or null when there is none. The other side of each transfer, which points back to the paying account,
  /// is left out so no transfer counts twice.
  ({String text, List<Transaction> transfers})? usualTransfersOf(Transaction t) {
    for (final String text in bookkeepingTextsOf(t)) {
      final List<Transaction> transfers = (transfersByText[text] ?? const <Transaction>[])
          .where(
            (Transaction x) =>
                x.relatedAccount!.uniqueId != t.fieldAccountId.value &&
                x.relatedAccount!.fieldCurrency.value == t.currency,
          )
          .toList();
      final int categorizedCount = categorizedByText[text] ?? 0;
      if (transfers.length >= usualTransferMinCount && transfers.length > categorizedCount) {
        return (text: text, transfers: transfers);
      }
      if (categorizedCount > 0 && categorizedCount >= transfers.length) {
        return null;
      }
    }
    return null;
  }

  /// Returns the payee of [t] with the transfers of its account that had it and the same amount, to another account in
  /// [t]'s currency, or null when there are fewer than [usualTransferMinCount].
  ({String text, List<Transaction> transfers})? repeatedTransfersOf(Transaction t) {
    if (t.payeeName.trim().isEmpty) {
      return null;
    }
    final String payee = bookkeepingTextsOf(t).first;
    final List<Transaction> transfers = (transfersByText[payee] ?? const <Transaction>[])
        .where(
          (Transaction x) =>
              x.fieldAccountId.value == t.fieldAccountId.value &&
              x.relatedAccount!.uniqueId != t.fieldAccountId.value &&
              x.relatedAccount!.fieldCurrency.value == t.currency &&
              isConsideredZero(x.amount - t.amount),
        )
        .toList();
    return transfers.length >= usualTransferMinCount ? (text: payee, transfers: transfers) : null;
  }

  // The flagged transactions, each with what its payee or memo was transferred to, and the account the evidence tells
  final List<_FlaggedPayment> flagged = <_FlaggedPayment>[];
  for (final Transaction t in live) {
    if (t.isTransfer || t.isSplit || excludedIds.contains(t.uniqueId)) {
      continue;
    }
    final ({String text, List<Transaction> transfers})? usual =
        (t.fieldCategoryId.value == unsetId ? usualTransfersOf(t) : null) ?? repeatedTransfersOf(t);
    if (usual == null) {
      continue;
    }
    final Map<Account, int> counts = countBy(usual.transfers, (Transaction x) => x.relatedAccount!);
    if (counts.keys.any((Account a) => records.copiedTransferOf(t, a) != null)) {
      continue;
    }
    final List<Account> ranked = counts.keys.where((Account a) => !records.isRuledOut(t, a)).toList()
      ..sort((Account a, Account b) => counts[b]!.compareTo(counts[a]!));
    if (ranked.isEmpty) {
      continue;
    }
    flagged.add((
      t: t,
      text: usual.text,
      transfers: usual.transfers,
      ranked: ranked,
      account: _evidenceAccountOf(t, ranked, regularByAccount),
    ));
  }

  // Per paying account, payee or memo and day: the accounts paid that day, the amounts paid to them, and how many
  // flagged payments the evidence leaves unexplained
  final Map<String, Set<Account>> takenByDay = <String, Set<Account>>{};
  final Map<String, List<double>> paidByDay = <String, List<double>>{};
  final Map<String, int> unexplainedByDay = <String, int>{};
  for (final MapEntry<String, List<Transaction>> entry in transfersByText.entries) {
    for (final Transaction x in entry.value.where((Transaction x) => x.fieldDateTime.value != null)) {
      final String key = _dayKeyOf(x, entry.key);
      (takenByDay[key] ??= <Account>{}).add(x.relatedAccount!);
      (paidByDay[key] ??= <double>[]).add(x.amount);
    }
  }
  for (final _FlaggedPayment f in flagged.where((_FlaggedPayment f) => f.t.fieldDateTime.value != null)) {
    final String key = _dayKeyOf(f.t, f.text);
    if (f.account == null) {
      unexplainedByDay[key] = (unexplainedByDay[key] ?? 0) + 1;
    } else {
      (takenByDay[key] ??= <Account>{}).add(f.account!);
      (paidByDay[key] ??= <double>[]).add(f.t.amount);
    }
  }

  /// Returns the account [f], unexplained by evidence, goes to, from the other payments of its day and the dates, or
  /// null. Only a payment alone unexplained on its day is placed: one bill went to each account, so the accounts paid
  /// that day are ruled out; one left is it, else the dates tell among those left. A payment of the same amount as
  /// another of its day may be a copy of it rather than another bill, so it is not placed.
  Account? accountByDayOf(_FlaggedPayment f) {
    final String key = _dayKeyOf(f.t, f.text);
    if (unexplainedByDay[key] != 1 ||
        (paidByDay[key] ?? const <double>[]).any((double amount) => isConsideredZero(amount - f.t.amount))) {
      return null;
    }
    final Set<Account> taken = takenByDay[key] ?? const <Account>{};
    final List<Account> left = f.ranked.where((Account a) => !taken.contains(a)).toList();
    if (taken.isNotEmpty && left.length == 1) {
      return left.single;
    }
    return _dateAccountOf(f.t, f.transfers.where((Transaction x) => left.contains(x.relatedAccount)).toList());
  }

  final Map<String, ({String text, List<Account> accounts, Account? account, List<Transaction> transactions})> groups =
      <String, ({String text, List<Account> accounts, Account? account, List<Transaction> transactions})>{};
  for (final _FlaggedPayment f in flagged) {
    final Transaction t = f.t;
    final Account? account = f.account ?? (t.fieldDateTime.value == null ? null : accountByDayOf(f));
    final String groupKey =
        '${bookkeepingTextsOf(t).first}$suggestionKeySeparator'
        '${account?.uniqueId ?? f.ranked.map((Account a) => a.uniqueId).join(suggestionAccountsSeparator)}';
    groups.putIfAbsent(
      groupKey,
      () => (
        text: suggestionTextOf(t),
        accounts: account == null ? f.ranked : <Account>[account, ...f.ranked.where((Account a) => a != account)],
        account: account,
        transactions: <Transaction>[],
      ),
    );
    groups[groupKey]!.transactions.add(t);
  }
  return <BookkeepingSuggestion>[
    for (final ({String text, List<Account> accounts, Account? account, List<Transaction> transactions}) group
        in groups.values)
      BookkeepingSuggestion.forTransactions(
        kind: SuggestionKind.usualTransfer,
        severity: SuggestionSeverity.suggestion,
        subject:
            '${group.text}${SharedStrings.arrow}'
            '${group.account?.fieldName.value ?? group.accounts.map((Account a) => a.fieldName.value).join(
                  suggestionAccountsSeparator,
                )}',
        transactions: group.transactions,
        accounts: group.accounts,
        suggestedAccount: group.account,
      ),
  ];
}

/// Finds the regular transactions of [live], categorized or not, that look like missed transfers with [account], oldest
/// first: from one account, at least [usualTransferMinCount] transfers with [account] had the same amount and the same
/// payee or memo. Only those of [amount], compared without its sign, when given.
///
/// Unlike [findUsualTransfers], which must also tell the account, the account is known here, so the memo is enough even
/// for a payment filed in a category. Those the records leave no room for ([TransferConflicts]) are skipped.
List<Transaction> findMissedTransfersWith(Account account, List<Transaction> live, {double? amount}) {
  /// Returns what identifies the recurring payment [t] is one of: its account, signed amount and payee or memo.
  Iterable<(int, String, String)> keysOf(Transaction t) => bookkeepingTextsOf(
    t,
  ).map((String text) => (t.fieldAccountId.value, t.amount.toStringAsFixed(_amountDecimals), text));

  final Map<(int, String, String), int> transferCounts = countBy(
    live.where((Transaction t) => t.relatedAccount?.uniqueId == account.uniqueId).expand(keysOf),
    ((int, String, String) key) => key,
  );
  final TransferConflicts records = TransferConflicts(live);
  return sortOldestFirst(
    live
        .where(
          (Transaction t) =>
              t.fieldDateTime.value != null &&
              t.fieldAccountId.value != account.uniqueId &&
              t.currency == account.getAccountCurrencyAsText() &&
              isTransferMatchEligible(t, includeClosedAccounts: true) &&
              (amount == null || isConsideredZero(t.amount.abs() - amount.abs())) &&
              keysOf(t).any(((int, String, String) key) => (transferCounts[key] ?? 0) >= usualTransferMinCount) &&
              !records.isRuledOut(t, account) &&
              records.copiedTransferOf(t, account) == null,
        )
        .toList(),
  );
}

/// Returns the id of the category to give [t] when it becomes a transfer with [account]: the one most of the earlier
/// transfers of [live] had, those between the same two accounts with the same payee or memo. Returns null, to keep the
/// category of [t], when fewer than [usualTransferMinCount] of them have one, or when [t] is split.
int? usualTransferCategoryIdOf(Transaction t, Account account, Iterable<Transaction> live) {
  if (t.isSplit) {
    return null;
  }
  final Set<String> texts = bookkeepingTextsOf(t).toSet();
  final List<Transaction> earlier = live
      .where(
        (Transaction x) =>
            x.fieldAccountId.value == t.fieldAccountId.value &&
            x.relatedAccount?.uniqueId == account.uniqueId &&
            x.fieldCategoryId.value != unsetId &&
            bookkeepingTextsOf(x).any(texts.contains),
      )
      .toList();
  if (earlier.length < usualTransferMinCount) {
    return null;
  }
  final Map<int, int> counts = countBy(earlier, (Transaction x) => x.fieldCategoryId.value);
  return counts.keys.reduce((int a, int b) => counts[b]! > counts[a]! ? b : a);
}

/// Returns the category of [t] in [data] before and after it becomes a transfer with [account], as "old → new", or
/// null when it keeps its category ([usualTransferCategoryIdOf]).
String? transferCategoryChangeOf(Transaction t, Account account, DataAbstract data) {
  final int? categoryId = usualTransferCategoryIdOf(t, account, data.getTransactions());
  return categoryId == null || categoryId == t.fieldCategoryId.value
      ? null
      : '${t.categoryName}${SharedStrings.arrow}${data.getCategoryNameFromId(categoryId)}'.trim();
}

/// Returns which of [accounts], those the transfers of the same payee or memo went to, [t] goes to by evidence, or
/// null when it cannot be told so. The only account is it. Otherwise, by amount: the only one of them holding a
/// regular transaction of [regularByAccount] (by account id) of the opposite amount within [paymentSettleDays] of
/// [t] ([hasReceivedAmount]); only regular ones, as a transfer received is one of the usual transfers, already
/// recorded, not [t] downloaded unlinked. Then by statement: the only one whose charges [t] pays in full, as
/// [_paysStatementOf] tells.
Account? _evidenceAccountOf(Transaction t, List<Account> accounts, Map<int, List<Transaction>> regularByAccount) {
  final DateTime? date = t.fieldDateTime.value;
  if (accounts.length == 1 || date == null) {
    return accounts.length == 1 ? accounts.single : null;
  }
  final DateTime day = calendarDayUtc(date);
  final List<Account> received = accounts
      .where(
        (Account a) => hasReceivedAmount(
          regularByAccount[a.uniqueId] ?? const <Transaction>[],
          -t.amount,
          from: day.subtract(const Duration(days: paymentSettleDays)),
          to: day.add(const Duration(days: paymentSettleDays)),
        ),
      )
      .toList();
  if (received.length == 1) {
    return received.single;
  }
  // Whole days first, the stronger evidence; splitting a day only when they tell nothing
  for (final bool splitsDay in <bool>[false, true]) {
    final List<Account> billed = accounts
        .where(
          (Account a) =>
              _paysStatementOf(t, regularByAccount[a.uniqueId] ?? const <Transaction>[], splitsDay: splitsDay),
        )
        .toList();
    if (billed.isNotEmpty) {
      return billed.length == 1 ? billed.single : null;
    }
  }
  return null;
}

/// Returns the account the dated [transfers] of the same payee or memo tell [t] goes to, or null when they do not:
/// the account of the transfers just before and just after [t] when they agree, or, before the first transfer or
/// after the last, the account of the [usualTransferMinCount] nearest when they all went to it.
Account? _dateAccountOf(Transaction t, List<Transaction> transfers) {
  final DateTime date = t.fieldDateTime.value!;
  final List<Transaction> dated = sortOldestFirst(
    transfers.where((Transaction x) => x.fieldDateTime.value != null).toList(),
  );
  final List<Transaction> before = dated
      .where((Transaction x) => !x.fieldDateTime.value!.isAfter(date))
      .toList()
      .reversed
      .toList();
  final List<Transaction> after = dated.where((Transaction x) => x.fieldDateTime.value!.isAfter(date)).toList();
  final Set<Account> nearest = before.isNotEmpty && after.isNotEmpty
      ? <Account>{before.first.relatedAccount!, after.first.relatedAccount!}
      : <Account>{
          for (final Transaction x in <Transaction>[...before, ...after].take(usualTransferMinCount)) x.relatedAccount!,
        };
  return nearest.length == 1 ? nearest.single : null;
}

/// The transfers of one finding of [findMisdirectedTransfers]: those of the payee or memo [text] that went to [from]
/// but belong to [to], with the payment of each one's day that stays in [from], by the transfer's id ([kept]).
typedef _MisdirectedGroup = ({
  String text,
  Account from,
  Account to,
  List<Transaction> transactions,
  Map<int, Transaction> kept,
});

/// Finds the transfers of [live] recorded to the wrong one of the accounts a payee or memo pays. On a day an account
/// paid it twice and both payments went to one account, while another account its payments usually go to (at least
/// [usualTransferMinCount] times, in the same currency) received none, one bill went to each: when only one of the two
/// pays the statement of the account they went to ([_paysStatementOf]), and the other pays the statement of the
/// account that received none, or that account holds no charges to tell by, the other belongs there. Transfers whose
/// other side is reconciled are left alone. One finding per paying account, payee or memo and pair of accounts,
/// suggesting the right account and keeping, for each transfer, the payment of its day that stays.
List<BookkeepingSuggestion> findMisdirectedTransfers(List<Transaction> live) {
  final Map<String, List<Transaction>> byPayee = groupBy(
    live.where(
      (Transaction t) =>
          t.isTransfer && t.relatedAccount != null && t.fieldDateTime.value != null && bookkeepingTextsOf(t).isNotEmpty,
    ),
    (Transaction t) => '${t.fieldAccountId.value}$suggestionKeySeparator${bookkeepingTextsOf(t).first}',
  );
  final Map<int, List<Transaction>> regularByAccount = datedByAccount(live, regularOnly: true);
  final Map<String, _MisdirectedGroup> groups = <String, _MisdirectedGroup>{};
  for (final List<Transaction> transfers in byPayee.values) {
    final Map<Account, int> counts = countBy(transfers, (Transaction x) => x.relatedAccount!);
    final List<Account> usual = <Account>[
      for (final MapEntry<Account, int> e in counts.entries)
        if (e.value >= usualTransferMinCount && e.key.fieldCurrency.value == transfers.first.currency) e.key,
    ];
    if (usual.length < _billsOfOneDay) {
      continue;
    }
    for (final List<Transaction> day in groupBy(
      transfers,
      (Transaction x) => calendarDayUtc(x.fieldDateTime.value!),
    ).values) {
      final Map<Account, List<Transaction>> byAccount = groupBy(day, (Transaction x) => x.relatedAccount!);
      final List<Account> unpaid = usual.where((Account a) => !byAccount.containsKey(a)).toList();
      if (unpaid.length != 1) {
        continue;
      }
      for (final MapEntry<Account, List<Transaction>> entry in byAccount.entries.where(
        (MapEntry<Account, List<Transaction>> e) => e.value.length == _billsOfOneDay,
      )) {
        final List<Transaction> strays = entry.value
            .where(
              (Transaction x) => !_paysStatementOf(x, regularByAccount[entry.key.uniqueId] ?? const <Transaction>[]),
            )
            .toList();
        final Transaction? stray = strays.length == 1 ? strays.single : null;
        // The stray must pay the other account's statement, unless that account holds no charges to tell by (they
        // were never downloaded); its other side must not be reconciled, as moving it would undo a statement
        final List<Transaction> otherCharges = regularByAccount[unpaid.single.uniqueId] ?? const <Transaction>[];
        if (stray == null ||
            !(_paysStatementOf(stray, otherCharges) || !_hasChargesForStatementOf(stray, otherCharges)) ||
            stray.instanceOfTransfer?.relatedTransaction?.fieldStatus.value == TransactionStatus.reconciled) {
          continue;
        }
        final String text = suggestionTextOf(stray);
        final _MisdirectedGroup group = groups.putIfAbsent(
          '${stray.fieldAccountId.value}$suggestionKeySeparator$text$suggestionKeySeparator'
          '${entry.key.uniqueId}$suggestionKeySeparator${unpaid.single.uniqueId}',
          () => (
            text: text,
            from: entry.key,
            to: unpaid.single,
            transactions: <Transaction>[],
            kept: <int, Transaction>{},
          ),
        );
        group.transactions.add(stray);
        group.kept[stray.uniqueId] = entry.value.firstWhere((Transaction x) => x != stray);
      }
    }
  }
  return <BookkeepingSuggestion>[
    for (final _MisdirectedGroup group in groups.values)
      BookkeepingSuggestion.forTransactions(
        kind: SuggestionKind.misdirectedTransfer,
        severity: SuggestionSeverity.warning,
        subject: '${group.text}: ${group.from.fieldName.value}${SharedStrings.arrow}${group.to.fieldName.value}',
        transactions: group.transactions,
        accounts: <Account>[group.to],
        suggestedAccount: group.to,
        keptPayments: group.kept,
      ),
  ];
}

/// Returns whether [payment] pays in full a statement of the account whose regular transactions are [charges]: those
/// of a run of whole days add up to it, the run ending within [creditCardLookbackDays] before the payment and lasting
/// at most [_statementMaxDays]. Only the charges count, not the account's balance, which payments recorded elsewhere
/// throw off.
///
/// When [splitsDay], the first or the last day of a run of at least [_splitStatementMinDays] may be split instead, its
/// first or last charges belonging to the statement before or after: a statement can close in the middle of a day.
bool _paysStatementOf(Transaction payment, List<Transaction> charges, {bool splitsDay = false}) {
  final DateTime paidOn = calendarDayUtc(payment.fieldDateTime.value!);
  final DateTime lastEnd = paidOn.subtract(const Duration(days: creditCardLookbackDays));
  // The running totals of each day of charges that a statement paid by [payment] could hold, oldest first
  final Map<DateTime, List<double>> byDay = SplayTreeMap<DateTime, List<double>>();
  for (final Transaction c in _chargesForStatementOf(payment, charges)) {
    final List<double> totals = byDay[calendarDayUtc(c.fieldDateTime.value!)] ??= <double>[];
    totals.add((totals.lastOrNull ?? _zero) + c.amount);
  }

  /// Whether leaving the first or the last charges of [day] out of a run takes [excess] off its total.
  bool splitLeavesOut(DateTime day, double excess) {
    final List<double> totals = byDay[day]!;
    return totals
        .take(totals.length - 1)
        .any((double first) => isConsideredZero(first - excess) || isConsideredZero(totals.last - first - excess));
  }

  final List<DateTime> days = byDay.keys.toList();
  for (int end = days.length - 1; end >= 0 && !days[end].isBefore(lastEnd); end--) {
    double sum = _zero;
    for (int start = end; start >= 0 && days[end].difference(days[start]).inDays <= _statementMaxDays; start--) {
      sum += byDay[days[start]]!.last;
      final double excess = sum - payment.amount;
      if (splitsDay
          ? days[end].difference(days[start]).inDays >= _splitStatementMinDays &&
                (splitLeavesOut(days[start], excess) || splitLeavesOut(days[end], excess))
          : isConsideredZero(excess)) {
        return true;
      }
    }
  }
  return false;
}

/// Returns the [charges] a statement paid by [payment] could hold: from [_statementMaxDays] before the earliest day it
/// may close ([creditCardLookbackDays] before the payment) to the payment's day.
Iterable<Transaction> _chargesForStatementOf(Transaction payment, List<Transaction> charges) {
  final DateTime paidOn = calendarDayUtc(payment.fieldDateTime.value!);
  final DateTime firstStart = paidOn.subtract(const Duration(days: creditCardLookbackDays + _statementMaxDays));
  return charges.where((Transaction c) {
    final DateTime day = calendarDayUtc(c.fieldDateTime.value!);
    return !day.isBefore(firstStart) && !day.isAfter(paidOn);
  });
}

/// Returns whether the account whose regular transactions are [charges] holds any a statement paid by [payment]
/// could hold, so its statements can tell whether [payment] pays it.
bool _hasChargesForStatementOf(Transaction payment, List<Transaction> charges) =>
    _chargesForStatementOf(payment, charges).isNotEmpty;

/// Returns the key of the payments of [text] made from the account of the dated [t] on its day.
String _dayKeyOf(Transaction t, String text) =>
    '${t.fieldAccountId.value}$suggestionKeySeparator$text$suggestionKeySeparator${calendarDayUtc(t.fieldDateTime.value!)}';

/// Points each of [transfers] at [account] instead of the account it went to: the other side of each moves there, as
/// the transaction editor does when a transfer's account changes; as pending edits recorded in [data]. Nothing is
/// saved.
void redirectTransfers(List<Transaction> transfers, Account account, DataAbstract data) {
  for (final Transaction t in transfers) {
    t.recordEdit(() => data.verifyApplyTransfer(transaction: t, relatedAccount: account));
  }
  data.updateAll();
}
