import 'package:money/shared/domain/card_statement_outcome_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';

/// One statement of a credit card: its transactions from [first] to [last] (the statement-close row), and the
/// [payment] that paid it, if any. Found with the balances, it frames the card's transactions in the info panel.
class CardStatement {
  /// Creates the statement from [first] to [last], whose net [charges] leave [balance] owed, ending as [outcome],
  /// paid by [payment] when one followed.
  const CardStatement({
    required this.first,
    required this.last,
    required this.charges,
    required this.balance,
    required this.outcome,
    this.payment,
  });

  /// Running balance of the card at [last]: what the statement asks to pay, negative when owed.
  final double balance;

  /// Sum of the statement's transactions other than payments: charges, less refunds, as a negative amount.
  final double charges;

  /// First transaction of the statement.
  final Transaction first;

  /// Last transaction of the statement: the statement-close row, or the card's last row when unpaid.
  final Transaction last;

  /// How the statement ended.
  final CardStatementOutcome outcome;

  /// The payment that paid, or tried to pay, the statement; null when unpaid.
  final Transaction? payment;

  /// What the payment leaves unpaid (negative) or overpaid (positive): zero for a paid statement, unless
  /// the next charges used up what was overpaid.
  double get difference => balance + (payment?.fieldAmount.value.asDouble() ?? 0);
}
