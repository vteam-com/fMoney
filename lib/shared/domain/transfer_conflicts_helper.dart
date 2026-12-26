import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// Tells when the books show that money never moved between a transaction's account and another one, so that turning
/// the transaction into a transfer there would record money that never moved.
class TransferConflicts {
  /// Indexes [transactions], those of all the accounts, once for any number of checks.
  TransferConflicts(Iterable<Transaction> transactions) {
    for (final Transaction t in transactions) {
      final DateTime? date = t.fieldDateTime.value;
      if (date == null) {
        continue;
      }
      if (t.fieldStatus.value == TransactionStatus.reconciled) {
        final DateTime day = calendarDayUtc(date);
        final DateTime? last = _reconciledThrough[t.fieldAccountId.value];
        if (last == null || day.isAfter(last)) {
          _reconciledThrough[t.fieldAccountId.value] = day;
        }
      }
      final Account? other = t.relatedAccount;
      if (other != null) {
        (_transfers[(t.fieldAccountId.value, other.uniqueId)] ??= <Transaction>[]).add(t);
      }
    }
  }

  /// The day of the last reconciled transaction of each account, by account id.
  final Map<int, DateTime> _reconciledThrough = <int, DateTime>{};

  /// The dated transfers by the ids of the account holding them and of the account on their other side.
  final Map<(int, int), List<Transaction>> _transfers = <(int, int), List<Transaction>>{};

  /// Whether [account] is closed at a zero balance, which a new transaction there would leave off zero.
  static bool isClosedAtZero(Account account) => account.isClosed() && isConsideredZero(account.balance);

  /// Returns the day [account] is reconciled through when [t] is dated on or before it, else null: its statements
  /// already agree without [t]'s money.
  DateTime? reconciledThroughOf(Transaction t, Account account) {
    final DateTime? date = t.fieldDateTime.value;
    final DateTime? through = _reconciledThrough[account.uniqueId];
    return date == null || through == null || calendarDayUtc(date).isAfter(through) ? null : through;
  }

  /// Returns the transfer with [account] that [t] is a copy of, or null: one of the same amount, in [t]'s own account,
  /// within [paymentSettleDays].
  Transaction? copiedTransferOf(Transaction t, Account account) {
    final DateTime? date = t.fieldDateTime.value;
    return date == null
        ? null
        : _transfers[(t.fieldAccountId.value, account.uniqueId)]?.firstWhereOrNull(
            (Transaction x) =>
                isConsideredZero(x.amount - t.amount) &&
                calendarDaysBetween(x.fieldDateTime.value!, date) <= paymentSettleDays,
          );
  }

  /// Whether the records of [account] leave no room for the other side of [t]: it is closed at a zero balance, or
  /// reconciled on or after [t]'s day.
  bool isRuledOut(Transaction t, Account account) => isClosedAtZero(account) || reconciledThroughOf(t, account) != null;
}
