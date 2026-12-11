import 'dart:math' as math;

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';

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
const int _monthsPerYear = 12;

/// Finds the stretches of the [accounts]' histories that a bank statement should cover but does not, as of [today]:
///
/// * months without any of the [transactions] in an account that has some nearly every month (a statement that was
///   never downloaded), including the full months since its last transaction when it is open;
/// * intervals between reconciled statements much longer than the account's usual one (statements never
///   reconciled), including the time since its last statement, or since more than its reconcile warning months.
///
/// Accounts that are never reconciled, or quiet most months, have no usual rhythm to break and are skipped.
/// Returns the gaps account by account, oldest first.
List<StatementGap> findStatementGaps({
  required Iterable<Account> accounts,
  required Iterable<Transaction> transactions,
  required DateTime today,
}) {
  final Map<int, List<Transaction>> byAccount = <int, List<Transaction>>{};
  for (final Transaction t in transactions) {
    if (t.fieldDateTime.value != null) {
      byAccount.putIfAbsent(t.fieldAccountId.value, () => <Transaction>[]).add(t);
    }
  }
  return <StatementGap>[
    for (final Account account in accounts) ...<StatementGap>[
      ..._downloadGaps(account, byAccount[account.uniqueId] ?? <Transaction>[], today),
      ..._reconcileGaps(account, byAccount[account.uniqueId] ?? <Transaction>[], today),
    ],
  ];
}

/// Returns the months without transactions in [account], whose [transactions] are given, as of [today].
List<StatementGap> _downloadGaps(Account account, List<Transaction> transactions, DateTime today) {
  if (transactions.isEmpty) {
    return <StatementGap>[];
  }
  final Set<int> active = <int>{for (final Transaction t in transactions) _monthOf(t.fieldDateTime.value!)};
  final int first = active.reduce(math.min);
  // An open account should have transactions up to last month; this month's statement may not be out yet.
  final int last = account.isOpen ? _monthOf(today) - 1 : active.reduce(math.max);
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
      gaps.add(
        StatementGap(
          account: account,
          kind: StatementGapKind.noTransactions,
          from: _firstDayOf(emptySince),
          to: _firstDayOf(month).subtract(const Duration(days: 1)),
          missingStatements: month - emptySince,
        ),
      );
      emptySince = null;
    }
  }
  return gaps;
}

/// Returns the intervals of [account], whose [transactions] are given, that went without a reconciled statement for
/// longer than usual, as of [today].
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

  StatementGap gap(DateTime from, DateTime to) => StatementGap(
    account: account,
    kind: StatementGapKind.notReconciled,
    from: from,
    to: to,
    missingStatements: math.max(1, (to.difference(from).inDays / usualDays).round() - 1),
  );

  final List<StatementGap> gaps = <StatementGap>[
    for (int i = 1; i < statements.length; i++)
      if (statements[i].difference(statements[i - 1]).inDays > longestUsualDays) gap(statements[i - 1], statements[i]),
  ];
  // The account's own reconcile warning, in months, replaces its usual rhythm for the time since the last statement.
  final int warningMonths = account.fieldReconcileWarning.value;
  final double overdueDays = warningMonths > 0 ? warningMonths * _daysPerMonth : longestUsualDays;
  if (account.isOpen && today.difference(statements.last).inDays > overdueDays) {
    gaps.add(gap(statements.last, today));
  }
  return gaps;
}

/// Returns the number of the month of [date], counting from year 0.
int _monthOf(DateTime date) => date.year * _monthsPerYear + date.month - 1;

/// Returns the first day of the month numbered [month] by [_monthOf].
DateTime _firstDayOf(int month) => DateTime(month ~/ _monthsPerYear, month % _monthsPerYear + 1);
