import 'dart:math' as math;

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/accounts_collection.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// One reconciliation of [account] against a bank statement.
///
/// The statement starts from the [reconciledBalance] (opening balance plus every
/// reconciled transaction). The user marks the transactions that appear on the
/// statement as cleared; once the [clearedBalance] equals [statementBalance],
/// [finish] turns those cleared transactions into reconciled ones.
class ReconcileService {
  /// Starts reconciling [account] against a statement dated [statementDate] whose
  /// ending balance is [statementBalance], in the account's own currency.
  ReconcileService({
    required this.account,
    required this.data,
    required DateTime statementDate,
    required this.statementBalance,
  }) : statementDate = statementDate.startOfDay;

  /// The account being reconciled.
  final Account account;

  /// Data access used to read the account's transactions and record the changes.
  final DataAbstract data;

  /// Ending balance printed on the statement.
  final double statementBalance;

  /// Closing date printed on the statement, without a time of day.
  final DateTime statementDate;

  /// Status each transaction marked by [clearAll] had before, to put it back in [undoClearAll].
  final Map<Transaction, TransactionStatus> _statusBeforeClearAll = <Transaction, TransactionStatus>{};

  /// True when clearing every transaction on this statement would match it to the cent.
  bool get balancesWhenAllCleared =>
      isConsideredZero(statementBalance - reconciledBalance - Transaction.sumOfAmounts(_pendingOnStatement));

  /// True when some transactions on this statement are not cleared yet.
  bool get canClearAll => _pendingOnStatement.any(_isNotCleared);

  /// True when every transaction on this statement is cleared, some of them by [clearAll].
  bool get canUndoClearAll => _statusBeforeClearAll.isNotEmpty && !canClearAll;

  /// Balance of the cleared transactions on this statement plus the [reconciledBalance].
  double get clearedBalance => reconciledBalance + Transaction.sumOfAmounts(_clearedOnStatement);

  /// Amount still unexplained: [statementBalance] minus [clearedBalance].
  double get difference => statementBalance - clearedBalance;

  /// True when transactions dated after this statement, up to [today], are left for a later one.
  bool hasNextStatement(DateTime today) => _pendingOf(account, data).any(
    (Transaction t) => !_isOnStatement(t) && !t.fieldDateTime.value!.isAfter(today.endOfDay),
  );

  /// True when the cleared transactions match the statement to the cent.
  bool get isBalanced => isConsideredZero(difference);

  /// Opening balance of the account plus all its reconciled transactions.
  double get reconciledBalance => reconciledBalanceOf(account, data);

  /// Marks every transaction on this statement as cleared; [undoClearAll] takes it back.
  void clearAll() {
    for (final Transaction transaction in _pendingOnStatement.where(_isNotCleared).toList()) {
      _statusBeforeClearAll[transaction] = transaction.fieldStatus.value;
      transaction.recordEdit(() => transaction.fieldStatus.value = TransactionStatus.cleared);
    }
  }

  /// Gives the transactions [clearAll] marked their earlier status; those the user cleared one by one stay cleared.
  void undoClearAll() {
    for (final Transaction transaction in _clearedOnStatement.toList()) {
      final TransactionStatus? before = _statusBeforeClearAll[transaction];
      if (before != null) {
        transaction.recordEdit(() => transaction.fieldStatus.value = before);
      }
    }
    _statusBeforeClearAll.clear();
  }

  /// Marks the cleared transactions on this statement as reconciled on [statementDate], records
  /// that date as the account's last reconciled statement, and returns how many were reconciled.
  ///
  /// Changes nothing and returns 0 while [isBalanced] is false.
  int finish() {
    if (!isBalanced) {
      return 0;
    }

    final List<Transaction> toReconcile = _clearedOnStatement.toList();
    for (final Transaction transaction in toReconcile) {
      transaction.recordEdit(() {
        transaction.fieldStatus.value = TransactionStatus.reconciled;
        transaction.fieldReconciledDate.value = statementDate;
      });
    }

    account.recordEdit(() => account.fieldLastBalance.value = statementDate, rebalance: true);

    return toReconcile.length;
  }

  /// True when [transaction] still needs to be checked against this statement:
  /// it is neither reconciled nor void, and is dated on or before [statementDate].
  bool isPending(Transaction transaction) => _isUnreconciled(transaction) && _isOnStatement(transaction);

  /// Returns the likely closing date of the next statement of [account] to reconcile, never after [today].
  ///
  /// It keeps the closing day of the last reconciled statement (the month's last day when there is none), and skips
  /// the months without transactions to reconcile. It is [today] when none are left after the last statement.
  static DateTime nextStatementDateOf(Account account, DataAbstract data, {required DateTime today}) {
    final DateTime? last = account.fieldLastBalance.value;
    final DateTime? oldest = _pendingOf(account, data)
        .map((Transaction t) => t.fieldDateTime.value!.startOfDay)
        .where((DateTime date) => last == null || date.isAfter(last.endOfDay))
        .fold<DateTime?>(null, oldestDate);
    if (oldest == null) {
      return today.startOfDay;
    }
    final bool closesOnLastDay = last == null || last.day == _lastDayOfMonth(monthIndexOf(last));

    /// The closing date of the statement ending in [month].
    DateTime closingIn(int month) {
      final int lastDay = _lastDayOfMonth(month);
      final int day = closesOnLastDay ? lastDay : math.min(last.day, lastDay);
      return firstDayOfMonthIndex(month).copyWith(day: day);
    }

    final int month = monthIndexOf(oldest);
    final DateTime closing = closingIn(month);
    final DateTime next = closing.isBefore(oldest) ? closingIn(month + 1) : closing;
    return next.isAfter(today) ? today.startOfDay : next;
  }

  /// Returns the opening balance of [account] plus the amounts of its reconciled transactions in [data].
  static double reconciledBalanceOf(Account account, DataAbstract data) {
    return account.fieldOpeningBalance.value.asDouble() +
        Transaction.sumOfAmounts(
          Accounts.transactionsOf(account, data).where(
            (Transaction t) => t.fieldStatus.value == TransactionStatus.reconciled,
          ),
        );
  }

  /// True when [account] can be reconciled; investment and loan accounts cannot,
  /// because their balance does not come from their transactions alone.
  static bool supportsAccount(Account account) {
    return !account.isInvestmentAccount() && account.fieldType.value != AccountType.loan;
  }

  /// Cleared transactions of the account dated on or before [statementDate].
  Iterable<Transaction> get _clearedOnStatement => _pendingOnStatement.where((Transaction t) => !_isNotCleared(t));

  /// Transactions of the account still to check against this statement, cleared or not.
  Iterable<Transaction> get _pendingOnStatement => Accounts.transactionsOf(account, data).where(isPending);

  /// True when [transaction] is not marked as cleared.
  static bool _isNotCleared(Transaction transaction) => transaction.fieldStatus.value != TransactionStatus.cleared;

  /// True when [transaction] is neither reconciled nor void.
  static bool _isUnreconciled(Transaction transaction) {
    final TransactionStatus status = transaction.fieldStatus.value;
    return status != TransactionStatus.reconciled && status != TransactionStatus.voided;
  }

  /// Returns the last day number of the month numbered [monthIndex] ([monthIndexOf]).
  static int _lastDayOfMonth(int monthIndex) =>
      firstDayOfMonthIndex(monthIndex + 1).subtract(const Duration(hours: 1)).day;

  /// Returns the dated transactions of [account] in [data] that are neither reconciled nor void.
  static Iterable<Transaction> _pendingOf(Account account, DataAbstract data) => Accounts.transactionsOf(
    account,
    data,
  ).where((Transaction t) => _isUnreconciled(t) && t.fieldDateTime.value != null);

  /// True when [transaction] is dated on or before [statementDate].
  bool _isOnStatement(Transaction transaction) {
    final DateTime? date = transaction.fieldDateTime.value;
    return date != null && !date.isAfter(statementDate.endOfDay);
  }
}
