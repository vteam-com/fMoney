import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// How far back from a card payment its statement balance is looked for: a statement is paid within this many days.
const int creditCardLookbackDays = 60;

const double _zero = 0.0;

/// Whether [t] is a payment of its card: money transferred in from another account. A refund, money in that is not
/// a transfer, is not.
bool isCardPayment(Transaction t) => t.amount > _zero && t.isTransfer;

/// Returns the running balance after each of [rows] (oldest first), as a card's balance column shows it, without
/// touching the rows' own [Transaction.balance].
List<double> runningBalancesOf(List<Transaction> rows) {
  double running = _zero;
  return <double>[for (final Transaction t in rows) running += t.amount];
}

/// Returns the indexes of the rows of a card (oldest first, dated) that the statement [payment] pays may close on,
/// newest first: from the last row sorted before [payment] down to [first], stopping before the rows older than
/// [creditCardLookbackDays] before it.
///
/// Rows are ordered as [Transaction.compareOldestFirst] orders them, by date then id: rows of the payment's own day
/// sorted after it do not belong to the statement it pays, whether [payment] is a row of the card or of the account
/// paying it.
Iterable<int> statementWindowOf(List<Transaction> rows, Transaction payment, {int first = 0}) sync* {
  final DateTime from = payment.fieldDateTime.value!.subtract(const Duration(days: creditCardLookbackDays));
  for (int i = _lastIndexBefore(rows, payment); i >= first && !rows[i].fieldDateTime.value!.isBefore(from); i--) {
    yield i;
  }
}

/// Returns the index of the newest row of [statementWindowOf] that [matches] (usually its running balance equals
/// what [payment] pays), or -1 when none does.
int indexOfBalanceInWindow(
  List<Transaction> rows,
  Transaction payment,
  bool Function(int index) matches, {
  int first = 0,
}) => statementWindowOf(rows, payment, first: first).firstWhere(matches, orElse: () => -1);

/// Returns the index of the last of [rows] (sorted by [Transaction.compareOldestFirst]) sorted before [payment], or
/// -1 when none is.
int _lastIndexBefore(List<Transaction> rows, Transaction payment) {
  int low = 0;
  int high = rows.length;
  while (low < high) {
    final int middle = (low + high) ~/ 2;
    if (Transaction.compareOldestFirst(rows[middle], payment) < 0) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low - 1;
}

/// True when the payment at [paymentIndex] of [rows] (oldest first, with running balances) pays more than is owed and
/// the charges after it use up exactly the extra, bringing the balance to zero within [creditCardLookbackDays] and
/// before another payment: a payoff that includes the last interest, posted after it.
bool isOverpaymentUsedUp(List<Transaction> rows, int paymentIndex) {
  final Transaction payment = rows[paymentIndex];
  final DateTime until = payment.fieldDateTime.value!.add(const Duration(days: creditCardLookbackDays));
  if (payment.balance <= _zero || isConsideredZero(payment.balance)) {
    return false;
  }
  for (final Transaction t in rows.skip(paymentIndex + 1)) {
    if (isCardPayment(t) || t.fieldDateTime.value!.isAfter(until)) {
      return false;
    }
    if (isConsideredZero(t.balance)) {
      return true;
    }
    if (t.balance < _zero) {
      return false;
    }
  }
  return false;
}
