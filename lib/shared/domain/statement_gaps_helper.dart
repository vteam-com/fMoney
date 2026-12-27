import 'dart:math' as math;

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_conflicts_helper.dart';

/// Months of history an account needs before its rhythm can tell a gap from a quiet period.
const int _minHistoryMonths = 6;

/// Share of its months an account must have transactions in to be expected to have some every month.
const double _regularActivityShare = 0.75;

/// An interval between statements this many times the usual one skips at least one statement.
const double _skippedStatementFactor = 1.5;

/// Statements needed before their usual interval is known.
const int _minStatements = 2;

/// Days of an average month, to turn day counts into months.
const double _daysPerMonth = 30.44;

/// Months in a year, to number months.

/// Finds the stretches of the [accounts]' histories that a bank statement should cover but does not, as of [today]:
///
/// * months without any of the [transactions] in an account that has some nearly every month (a statement that was
///   never downloaded), including the full months since its last transaction when it is open; not in an account closed
///   at zero, which balances without them;
/// * intervals between reconciled statements much longer than the account's usual one (statements never
///   reconciled), including the time since its last statement, or since more than its reconcile warning months, while
///   a transaction in them is still to reconcile: reconciling several statements at once closes them;
/// * for a credit card, which balances by its payments rather than by reconciling, the time from its first unbalanced
///   transaction ([Account.firstUnbalancedTransactionId]) to its last one, instead of its reconcile gaps.
///
/// Accounts that are never reconciled, or quiet most months, have no usual rhythm to break and are skipped.
/// Returns the gaps account by account, oldest first.
List<StatementGap> findStatementGaps({
  required Iterable<Account> accounts,
  required Iterable<Transaction> transactions,
  required DateTime today,
}) {
  final Map<int, List<Transaction>> byAccount = datedByAccount(transactions);
  return <StatementGap>[
    for (final Account account in accounts) ...<StatementGap>[
      ..._downloadGaps(account, byAccount[account.uniqueId] ?? <Transaction>[], today),
      if (account.isCreditAccount)
        ?_unpaidGap(account, byAccount[account.uniqueId] ?? <Transaction>[])
      else
        ..._reconcileGaps(account, byAccount[account.uniqueId] ?? <Transaction>[], today),
    ],
  ];
}

/// Finds the statement gaps of [accounts], every account of [data] when null, as of [today] ([findStatementGaps]),
/// among the transactions of [data] that count: not deleted nor voided. Every caller uses it, so the Assistant and the
/// AI tools report the same gaps.
List<StatementGap> findStatementGapsOf(DataAbstract data, {required DateTime today, Iterable<Account>? accounts}) =>
    findStatementGaps(
      accounts: accounts ?? data.getAccounts(),
      transactions: data.getTransactions().where((Transaction t) => t.fieldStatus.value != TransactionStatus.voided),
      today: today,
    );

/// Returns the gap of a credit [account], whose [transactions] are given oldest first, from its first unbalanced
/// transaction to its last one, or null when it balances.
StatementGap? _unpaidGap(Account account, List<Transaction> transactions) {
  final Transaction? first = transactions.firstWhereOrNull(
    (Transaction t) => t.uniqueId == account.firstUnbalancedTransactionId,
  );
  if (first == null) {
    return null;
  }
  final DateTime from = first.fieldDateTime.value!;
  final DateTime to = transactions.last.fieldDateTime.value!;
  return StatementGap(
    account: account,
    kind: StatementGapKind.notPaidOff,
    from: from,
    to: to,
    missingStatements: math.max(1, monthIndexOf(to) - monthIndexOf(from) + 1),
    transaction: first,
  );
}

/// Returns the transaction of [transactions] (oldest first, not empty) to show for a gap ending on [gapEnd]: the
/// first after it, else the last.
Transaction _transactionAfter(List<Transaction> transactions, DateTime gapEnd) =>
    transactions.firstWhereOrNull((Transaction t) => t.fieldDateTime.value!.isAfter(gapEnd)) ?? transactions.last;

/// Returns the months without transactions in [account], whose [transactions] are given oldest first, as of [today];
/// none when it was closed at zero: its balance is settled, so no statement is worth looking for.
List<StatementGap> _downloadGaps(Account account, List<Transaction> transactions, DateTime today) {
  if (transactions.isEmpty || TransferConflicts.isClosedAtZero(account)) {
    return <StatementGap>[];
  }
  final Set<int> active = <int>{for (final Transaction t in transactions) monthIndexOf(t.fieldDateTime.value!)};
  final int first = active.reduce(math.min);
  // An open account should have transactions up to last month; this month's statement may not be out yet.
  final int last = account.isOpen ? monthIndexOf(today) - 1 : active.reduce(math.max);
  final int months = last - first + 1;
  if (months < _minHistoryMonths || active.length < months * _regularActivityShare) {
    return <StatementGap>[];
  }
  final List<StatementGap> gaps = <StatementGap>[];
  int? emptySince;
  for (int month = first; month <= last + 1; month++) {
    final bool isEmpty = month <= last && !active.contains(month);
    if (isEmpty) {
      emptySince ??= month;
    } else if (emptySince != null) {
      final DateTime to = firstDayOfMonthIndex(month).subtract(const Duration(days: 1));
      gaps.add(
        StatementGap(
          account: account,
          kind: StatementGapKind.noTransactions,
          from: firstDayOfMonthIndex(emptySince),
          to: to,
          missingStatements: month - emptySince,
          transaction: _transactionAfter(transactions, to),
        ),
      );
      emptySince = null;
    }
  }
  return gaps;
}

/// Returns the intervals of [account], whose [transactions] are given oldest first, that went without a reconciled statement for
/// longer than usual and still hold a transaction to reconcile, as of [today].
List<StatementGap> _reconcileGaps(Account account, List<Transaction> transactions, DateTime today) {
  if (!ReconcileService.supportsAccount(account)) {
    return <StatementGap>[];
  }
  final List<DateTime> statements = <DateTime>{
    for (final Transaction t in transactions)
      if (t.fieldStatus.value == TransactionStatus.reconciled && t.fieldReconciledDate.value != null)
        t.fieldReconciledDate.value!,
  }.toList()..sort();
  if (statements.length < _minStatements) {
    return <StatementGap>[];
  }
  final List<int> intervals = <int>[
    for (int i = 1; i < statements.length; i++) statements[i].difference(statements[i - 1]).inDays,
  ]..sort();
  final int usualDays = intervals[intervals.length ~/ 2];
  final double longestUsualDays = usualDays * _skippedStatementFactor;

  /// The gap between the statements of [from] and [to], or null when all its transactions are reconciled.
  StatementGap? gap(DateTime from, DateTime to) {
    // The first transaction the missing statements should have reconciled
    final Transaction? toReconcile = transactions.firstWhereOrNull(
      (Transaction t) =>
          t.fieldStatus.value != TransactionStatus.reconciled &&
          t.fieldDateTime.value!.isAfter(from.endOfDay) &&
          !t.fieldDateTime.value!.isAfter(to.endOfDay),
    );
    return toReconcile == null
        ? null
        : StatementGap(
            account: account,
            kind: StatementGapKind.notReconciled,
            from: from,
            to: to,
            missingStatements: math.max(1, (to.difference(from).inDays / usualDays).round() - 1),
            transaction: toReconcile,
          );
  }

  final List<StatementGap> gaps = <StatementGap>[
    for (int i = 1; i < statements.length; i++)
      if (statements[i].difference(statements[i - 1]).inDays > longestUsualDays) ?gap(statements[i - 1], statements[i]),
  ];
  // The account's own reconcile warning, in months, replaces its usual rhythm for the time since the last statement.
  final int warningMonths = account.fieldReconcileWarning.value;
  final double overdueDays = warningMonths > 0 ? warningMonths * _daysPerMonth : longestUsualDays;
  if (account.isOpen && today.difference(statements.last).inDays > overdueDays) {
    final StatementGap? overdue = gap(statements.last, today);
    if (overdue != null) {
      gaps.add(overdue);
    }
  }
  return gaps;
}
