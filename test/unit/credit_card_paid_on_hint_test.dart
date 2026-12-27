import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/card_statement_model.dart';
import 'package:money/shared/domain/card_statement_outcome_model.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/statement_gaps_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';

import '../helpers/test_fixtures_helper.dart';

/// Appends a transaction of [amount] on [day] of May 2024 to [account]; [isTransfer] marks a card payment.
Transaction _addTransaction(Account account, int day, double amount, {bool isTransfer = false}) {
  final Transaction transaction = createTestTransaction(account, 'Shop', isTransfer: isTransfer);
  transaction.fieldDateTime.value = DateTime(2024, 5, day);
  transaction.fieldAmount.value.setAmount(amount);
  return transaction;
}

void main() {
  setUp(resetTestData);

  test('a payment that misses the statement balance shows the gap in the card currency', () {
    final Account card = createTestAccount('Visa');
    card.fieldType.value = AccountType.credit;
    card.fieldCurrency.value = 'EUR';
    final Transaction purchase = _addTransaction(card, 1, -100);
    _addTransaction(card, 10, 90, isTransfer: true);

    Data().accounts.onAllDataLoaded();

    expect(purchase.fieldPaidOn.value, endsWith('-€10,00'));
  });

  test('a payment equal to a recent statement balance marks that row paid on the payment date', () {
    final Account card = createTestAccount('Visa');
    card.fieldType.value = AccountType.credit;
    _addTransaction(card, 1, -60.10);
    final Transaction statementClose = _addTransaction(card, 2, -40);
    _addTransaction(card, 5, -5);
    final Transaction payment = _addTransaction(card, 10, 100.10, isTransfer: true);

    Data().accounts.onAllDataLoaded();

    expect(statementClose.fieldPaidOn.value, payment.dateTimeAsString);
  });

  test('a credit line is split into statements like a card', () {
    final Account line = createTestAccount('Line of credit')..fieldType.value = AccountType.creditLine;
    final Transaction statementClose = _addTransaction(line, 2, -40);
    final Transaction payment = _addTransaction(line, 10, 40, isTransfer: true);

    Data().accounts.onAllDataLoaded();

    expect(statementClose.fieldPaidOn.value, payment.dateTimeAsString);
    expect(Data().accounts.cardStatementOf(payment)?.outcome, CardStatementOutcome.paid);
  });

  group('first unbalanced transaction', () {
    /// Returns a new credit card named Visa.
    Account newCard() => createTestAccount('Visa')..fieldType.value = AccountType.credit;

    test('is none when every payment pays a statement balance and nothing old is left to pay', () {
      final Account card = newCard();
      _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 100, isTransfer: true);

      Data().accounts.onAllDataLoaded();

      expect(card.firstUnbalancedTransactionId, -1);
    });

    test('is the statement row of the first payment that pays no statement balance', () {
      final Account card = newCard();
      final Transaction firstMiss = _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 90, isTransfer: true);
      final Transaction secondMiss = _addTransaction(card, 12, -50);
      _addTransaction(card, 20, 40, isTransfer: true);

      Data().accounts.onAllDataLoaded();

      expect(secondMiss.fieldPaidOn.value, startsWith('⚠'));
      expect(card.firstUnbalancedTransactionId, firstMiss.uniqueId);
    });

    test('skips a difference made up since, by a statement paid in full', () {
      final Account card = newCard();
      _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 90, isTransfer: true); // 10 short
      _addTransaction(card, 12, -50);
      _addTransaction(card, 20, 60, isTransfer: true); // pays the -60 balance in full
      final Transaction stillOff = _addTransaction(card, 22, -30);
      _addTransaction(card, 30, 20, isTransfer: true);

      Data().accounts.onAllDataLoaded();

      expect(card.firstUnbalancedTransactionId, stillOff.uniqueId);
    });

    test('is none when a payoff includes the last interest, posted after it', () {
      final Account card = newCard();
      final Transaction close = _addTransaction(card, 1, -3347.50);
      final Transaction payoff = _addTransaction(card, 23, 3361.62, isTransfer: true);
      _addTransaction(card, 30, -14.12);

      Data().accounts.onAllDataLoaded();

      expect(card.firstUnbalancedTransactionId, -1);
      expect(close.fieldPaidOn.value, payoff.dateTimeAsString);
      expect(Data().accounts.cardStatementOf(close)?.outcome, CardStatementOutcome.paid);
      expect(findStatementGapsOf(Data(), today: DateTime(2024, 12, 2)), isEmpty);
    });

    /// Expects a payment of 110 for a balance of 100 to stay off, with what [addRest] adds to the card after it.
    void expectStillOff(void Function(Account card) addRest) {
      final Account card = newCard();
      final Transaction close = _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 110, isTransfer: true);
      addRest(card);

      Data().accounts.onAllDataLoaded();

      expect(close.fieldPaidOn.value, startsWith('⚠'));
    }

    test('stays on an overpayment no charge uses up', () => expectStillOff((_) {}));

    test('stays on an overpayment the next charges do not use up exactly', () {
      expectStillOff((Account card) {
        _addTransaction(card, 12, -4);
        _addTransaction(card, 13, -7);
      });
    });

    test('stays on an overpayment used up only after another payment', () {
      expectStillOff((Account card) {
        _addTransaction(card, 12, 5, isTransfer: true);
        _addTransaction(card, 13, -15);
      });
    });

    test('stays on an overpayment used up more than a statement cycle later', () {
      expectStillOff((Account card) {
        _addTransaction(card, 12, -10).fieldDateTime.value = DateTime(2024, 9, 1);
      });
    });

    test('is the first charge after the last payment when it was left unpaid for more than a cycle', () {
      final Account card = newCard();
      _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 100, isTransfer: true);
      final Transaction unpaid = _addTransaction(card, 12, -30);
      _addTransaction(card, 15, -20);

      Data().accounts.onAllDataLoaded();

      expect(card.firstUnbalancedTransactionId, unpaid.uniqueId);
    });

    test('is none for charges still within their statement cycle', () {
      final Account card = newCard();
      createTestTransaction(card, 'Shop')
        ..fieldDateTime.value = DateTime.now().subtract(const Duration(days: 3))
        ..fieldAmount.value.setAmount(-30);

      Data().accounts.onAllDataLoaded();

      expect(card.firstUnbalancedTransactionId, -1);
    });
  });

  group('statements', () {
    /// Returns a new credit card named Visa.
    Account newCard() => createTestAccount('Visa')..fieldType.value = AccountType.credit;

    test('a paid statement ends at its statement-close row, which its payment points back to', () {
      final Account card = newCard();
      final Transaction first = _addTransaction(card, 1, -60);
      final Transaction close = _addTransaction(card, 2, -40);
      final Transaction nextCharge = _addTransaction(card, 5, -5);
      final Transaction payment = _addTransaction(card, 10, 100, isTransfer: true);

      Data().accounts.onAllDataLoaded();

      final CardStatement statement = Data().accounts.cardStatementOf(close)!;
      expect(statement.outcome, CardStatementOutcome.paid);
      expect((statement.first, statement.last, statement.payment), (first, close, payment));
      expect((statement.charges, statement.balance, statement.difference), (-100, -100, 0));
      expect(Data().accounts.cardStatementOf(payment), same(statement));
      expect(payment.fieldPaidOn.value, '↑ ${close.dateTimeAsString}');
      expect((first.pairHighlightTopCap, close.pairHighlightBottomCap), (true, true));
      expect(close.pairHighlightColor, const Color(0xFF43A047));
      // The charge after the statement close starts the next statement, here left unpaid
      expect(nextCharge.pairHighlightTopCap, isTrue);
      expect(Data().accounts.cardStatementOf(nextCharge)?.outcome, CardStatementOutcome.unpaid);
    });

    test('a payment off the statement balance ends it in another color than a paid one', () {
      final Account card = newCard();
      final Transaction close = _addTransaction(card, 1, -100);
      _addTransaction(card, 10, 90, isTransfer: true);

      Data().accounts.onAllDataLoaded();

      final CardStatement statement = Data().accounts.cardStatementOf(close)!;
      expect(statement.outcome, CardStatementOutcome.mismatched);
      expect(statement.difference, -10);
      expect(close.pairHighlightColor, isNot(const Color(0xFF43A047)));
    });

    test('charges left unpaid since the last statement are framed red, summed on their first charge', () {
      final Account card = newCard();
      _addTransaction(card, 1, -100);
      final Transaction payment = _addTransaction(card, 10, 100, isTransfer: true);
      final Transaction unpaid = _addTransaction(card, 12, -30);
      final Transaction last = _addTransaction(card, 15, -20);

      Data().accounts.onAllDataLoaded();

      final CardStatement statement = Data().accounts.cardStatementOf(unpaid)!;
      expect(statement.outcome, CardStatementOutcome.unpaid);
      expect((statement.first, statement.last, statement.payment), (payment, last, null));
      expect((statement.charges, statement.balance), (-50, -50));
      expect(unpaid.fieldPaidOn.value, r'✗ -$50.00');
      expect(payment.pairHighlightTopCap, isTrue);
      expect(last.pairHighlightColor, unpaid.pairHighlightColor);
    });
  });
}
