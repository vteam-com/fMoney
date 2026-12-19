import 'dart:collection';

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/accounts_collection.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';

const double _zero = 0.0;

/// Fewest transfers recorded with one payee or memo before its uncategorized transactions look like missed transfers.
const int usualTransferMinCount = 3;

/// Payments of one payee or memo made the same day to two accounts: one bill each.
const int _billsOfOneDay = 2;

/// Most days a card statement spans, from its first charge to its last.
const int _statementMaxDays = 45;

/// An uncategorized payment [t] whose payee or memo [text] was usually recorded as one of [transfers], to the
/// [ranked] accounts (most used first), with the [account] the evidence tells it goes to, if any.
typedef _FlaggedPayment = ({
  Transaction t,
  String text,
  List<Transaction> transfers,
  List<Account> ranked,
  Account? account,
});

/// Finds the uncategorized regular transactions of [live] whose payee or memo was usually recorded as a transfer: at
/// least [usualTransferMinCount] times, and more often than in a category. Only transfers to another account in the
/// same currency count; transactions with no such account are skipped, and so are those in [excludedIds].
///
/// When the transfers went to several accounts, each transaction goes to the one the evidence tells
/// ([_evidenceAccountOf]); failing that, a payment alone unexplained on its day goes to the one account the other
/// payments of that day left, payments of one payee or memo made the same day going to different accounts, or else
/// where the dates tell ([_dateAccountOf]) among those left. Each finding groups the transactions of one payee or memo
/// going to one account, which it suggests, listed first among the accounts the transfers went to; those whose
/// account cannot be told are grouped apart, with the accounts most used first and none suggested.
List<BookkeepingSuggestion> findUsualTransfers(List<Transaction> live, {Set<int> excludedIds = const <int>{}}) {
  final Map<String, List<Transaction>> transfersByText = <String, List<Transaction>>{};
  final Map<String, int> categorizedByText = <String, int>{};
  for (final Transaction t in live) {
    final bool isTransferToAccount = t.isTransfer && t.relatedAccount != null;
    for (final String text in bookkeepingTextsOf(t)) {
      if (isTransferToAccount) {
        (transfersByText[text] ??= <Transaction>[]).add(t);
      } else if (!t.isTransfer && t.fieldCategoryId.value != unsetId) {
        categorizedByText[text] = (categorizedByText[text] ?? 0) + 1;
      }
    }
  }
  final Map<int, List<Transaction>> regularByAccount = _regularByAccount(live);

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
      if (transfers.length >= usualTransferMinCount && transfers.length > (categorizedByText[text] ?? 0)) {
        return (text: text, transfers: transfers);
      }
    }
    return null;
  }

  // The flagged transactions, each with what its payee or memo was transferred to, and the account the evidence tells
  final List<_FlaggedPayment> flagged = <_FlaggedPayment>[];
  for (final Transaction t in live) {
    if (t.isTransfer || t.isSplit || excludedIds.contains(t.uniqueId) || t.fieldCategoryId.value != unsetId) {
      continue;
    }
    final ({String text, List<Transaction> transfers})? usual = usualTransfersOf(t);
    if (usual == null) {
      continue;
    }
    final Map<Account, int> counts = <Account, int>{};
    for (final Transaction x in usual.transfers) {
      counts[x.relatedAccount!] = (counts[x.relatedAccount!] ?? 0) + 1;
    }
    final List<Account> ranked = counts.keys.toList()..sort((Account a, Account b) => counts[b]!.compareTo(counts[a]!));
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
    final String text = t.payeeName.trim().isEmpty ? t.fieldMemo.value.trim() : t.payeeName.trim();
    groups.putIfAbsent(
      groupKey,
      () => (
        text: text,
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
      BookkeepingSuggestion(
        kind: SuggestionKind.usualTransfer,
        severity: SuggestionSeverity.suggestion,
        key: suggestionKeyOf(SuggestionKind.usualTransfer, group.transactions),
        subject:
            '${group.text}$suggestionTransferArrow'
            '${group.account?.fieldName.value ?? group.accounts.map((Account a) => a.fieldName.value).join(
                  suggestionAccountsSeparator,
                )}',
        transactions: sortOldestFirst(group.transactions),
        amount: sumOfAbsoluteAmounts(group.transactions),
        accounts: group.accounts,
        suggestedAccount: group.account,
      ),
  ];
}

/// Returns which of [accounts], those the transfers of the same payee or memo went to, [t] goes to by evidence, or
/// null when it cannot be told so. The only account is it. Otherwise, by amount: the only one of them holding a
/// regular transaction of [regularByAccount] (by account id) of the opposite amount within [paymentSettleDays] of
/// [t]. Then by statement: the only one whose charges [t] pays in full, as [_paysStatementOf] tells.
Account? _evidenceAccountOf(Transaction t, List<Account> accounts, Map<int, List<Transaction>> regularByAccount) {
  final DateTime? date = t.fieldDateTime.value;
  if (accounts.length == 1 || date == null) {
    return accounts.length == 1 ? accounts.single : null;
  }
  final List<Account> received = accounts
      .where(
        (Account a) => (regularByAccount[a.uniqueId] ?? const <Transaction>[]).any(
          (Transaction o) =>
              isConsideredZero(o.amount + t.amount) &&
              o.fieldDateTime.value!.difference(date).inDays.abs() <= paymentSettleDays,
        ),
      )
      .toList();
  if (received.length == 1) {
    return received.single;
  }
  final List<Account> billed = accounts
      .where((Account a) => _paysStatementOf(t, regularByAccount[a.uniqueId] ?? const <Transaction>[]))
      .toList();
  return billed.length == 1 ? billed.single : null;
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

/// Finds the transfers of [live] recorded to the wrong one of the accounts a payee or memo pays. On a day an account
/// paid it twice and both payments went to one account, while another account its payments usually go to (at least
/// [usualTransferMinCount] times, in the same currency) received none, one bill went to each: when only one of the two
/// pays the statement of the account they went to ([_paysStatementOf]), and the other pays the statement of the
/// account that received none, or that account holds no charges to tell by, the other belongs there. Transfers whose
/// other side is reconciled are left alone. One finding per paying account, payee or memo and pair of accounts,
/// suggesting the right account.
List<BookkeepingSuggestion> findMisdirectedTransfers(List<Transaction> live) {
  final Map<String, List<Transaction>> byPayee = groupBy(
    live.where(
      (Transaction t) =>
          t.isTransfer && t.relatedAccount != null && t.fieldDateTime.value != null && bookkeepingTextsOf(t).isNotEmpty,
    ),
    (Transaction t) => '${t.fieldAccountId.value}$suggestionKeySeparator${bookkeepingTextsOf(t).first}',
  );
  final Map<int, List<Transaction>> regularByAccount = _regularByAccount(live);
  final Map<String, ({String text, Account from, Account to, List<Transaction> transactions})> groups =
      <String, ({String text, Account from, Account to, List<Transaction> transactions})>{};
  for (final List<Transaction> transfers in byPayee.values) {
    final Map<Account, int> counts = <Account, int>{};
    for (final Transaction x in transfers) {
      counts[x.relatedAccount!] = (counts[x.relatedAccount!] ?? 0) + 1;
    }
    final List<Account> usual = <Account>[
      for (final MapEntry<Account, int> e in counts.entries)
        if (e.value >= usualTransferMinCount && e.key.fieldCurrency.value == transfers.first.currency) e.key,
    ];
    if (usual.length < _billsOfOneDay) {
      continue;
    }
    for (final List<Transaction> day in groupBy(transfers, (Transaction x) => _dayOf(x.fieldDateTime.value!)).values) {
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
        final String text = stray.payeeName.trim().isEmpty ? stray.fieldMemo.value.trim() : stray.payeeName.trim();
        groups
            .putIfAbsent(
              '${stray.fieldAccountId.value}$suggestionKeySeparator$text$suggestionKeySeparator'
              '${entry.key.uniqueId}$suggestionKeySeparator${unpaid.single.uniqueId}',
              () => (text: text, from: entry.key, to: unpaid.single, transactions: <Transaction>[]),
            )
            .transactions
            .add(stray);
      }
    }
  }
  return <BookkeepingSuggestion>[
    for (final ({String text, Account from, Account to, List<Transaction> transactions}) group in groups.values)
      BookkeepingSuggestion(
        kind: SuggestionKind.misdirectedTransfer,
        severity: SuggestionSeverity.warning,
        key: suggestionKeyOf(SuggestionKind.misdirectedTransfer, group.transactions),
        subject: '${group.text}: ${group.from.fieldName.value}$suggestionTransferArrow${group.to.fieldName.value}',
        transactions: sortOldestFirst(group.transactions),
        amount: sumOfAbsoluteAmounts(group.transactions),
        accounts: <Account>[group.to],
        suggestedAccount: group.to,
      ),
  ];
}

/// Returns whether [payment] pays in full a statement of the account whose regular transactions are [charges]: those
/// of a run of whole days add up to it, the run ending within [creditCardLookbackDays] before the payment and lasting
/// at most [_statementMaxDays]. Only the charges count, not the account's balance, which payments recorded elsewhere
/// throw off.
bool _paysStatementOf(Transaction payment, List<Transaction> charges) {
  final DateTime paidOn = _dayOf(payment.fieldDateTime.value!);
  final DateTime lastEnd = paidOn.subtract(const Duration(days: creditCardLookbackDays));
  // The total of each day of charges that a statement paid by [payment] could hold, oldest first
  final Map<DateTime, double> byDay = SplayTreeMap<DateTime, double>();
  for (final Transaction c in _chargesForStatementOf(payment, charges)) {
    final DateTime day = _dayOf(c.fieldDateTime.value!);
    byDay[day] = (byDay[day] ?? _zero) + c.amount;
  }
  final List<DateTime> days = byDay.keys.toList();
  for (int end = days.length - 1; end >= 0 && !days[end].isBefore(lastEnd); end--) {
    double sum = _zero;
    for (int start = end; start >= 0 && days[end].difference(days[start]).inDays <= _statementMaxDays; start--) {
      sum += byDay[days[start]]!;
      if (isConsideredZero(sum - payment.amount)) {
        return true;
      }
    }
  }
  return false;
}

/// Returns the [charges] a statement paid by [payment] could hold: from [_statementMaxDays] before the earliest day it
/// may close ([creditCardLookbackDays] before the payment) to the payment's day.
Iterable<Transaction> _chargesForStatementOf(Transaction payment, List<Transaction> charges) {
  final DateTime paidOn = _dayOf(payment.fieldDateTime.value!);
  final DateTime firstStart = paidOn.subtract(const Duration(days: creditCardLookbackDays + _statementMaxDays));
  return charges.where((Transaction c) {
    final DateTime day = _dayOf(c.fieldDateTime.value!);
    return !day.isBefore(firstStart) && !day.isAfter(paidOn);
  });
}

/// Returns whether the account whose regular transactions are [charges] holds any a statement paid by [payment]
/// could hold, so its statements can tell whether [payment] pays it.
bool _hasChargesForStatementOf(Transaction payment, List<Transaction> charges) =>
    _chargesForStatementOf(payment, charges).isNotEmpty;

/// Returns the regular (not transfer) dated transactions of [live] by account id.
Map<int, List<Transaction>> _regularByAccount(List<Transaction> live) => groupBy(
  live.where((Transaction t) => !t.isTransfer && t.fieldDateTime.value != null),
  (Transaction t) => t.fieldAccountId.value,
);

/// Returns the key of the payments of [text] made from the account of the dated [t] on its day.
String _dayKeyOf(Transaction t, String text) =>
    '${t.fieldAccountId.value}$suggestionKeySeparator$text$suggestionKeySeparator${_dayOf(t.fieldDateTime.value!)}';

/// Returns the day of [dateTime], without its time.
DateTime _dayOf(DateTime dateTime) => DateTime(dateTime.year, dateTime.month, dateTime.day);

/// Points each of [transfers] at [account] instead of the account it went to: the other side of each moves there, as
/// the transaction editor does when a transfer's account changes; as pending edits recorded in [data]. Nothing is
/// saved.
void redirectTransfers(List<Transaction> transfers, Account account, DataAbstract data) {
  for (final Transaction t in transfers) {
    t.recordEdit(() => data.verifyApplyTransfer(transaction: t, relatedAccount: account));
  }
  data.updateAll();
}
