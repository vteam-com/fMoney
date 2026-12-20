import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/card_statement_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late Account card;

  setUp(() {
    resetTestData();
    card = createTestAccount('Visa')..fieldType.value = AccountType.credit;
  });
  tearDown(() => Data().clearExistingData());

  /// Adds a transaction of [amount] to [card] on [day] of May 2024; [isTransfer] marks a card payment.
  Transaction add(int day, double amount, {bool isTransfer = false}) =>
      createTestTransaction(card, 'Shop', amount: amount, date: DateTime(2024, 5, day), isTransfer: isTransfer);

  test('a card payment is money transferred in; a refund is not', () {
    expect(isCardPayment(add(1, 50, isTransfer: true)), isTrue);
    expect(isCardPayment(add(1, 50)), isFalse);
    expect(isCardPayment(add(1, -50, isTransfer: true)), isFalse);
  });

  test('running balances are computed without touching the rows', () {
    final List<Transaction> rows = <Transaction>[add(1, -10), add(2, -5), add(3, 15, isTransfer: true)];

    expect(runningBalancesOf(rows), <double>[-10, -15, 0]);
    expect(rows.map((Transaction t) => t.balance), everyElement(0));
  });

  test('the statement window ends before the payment, leaving out the rows of its day sorted after it', () {
    final Transaction old = add(1, -10);
    final Transaction sameDayBefore = add(20, -5);
    final Transaction payment = add(20, 15, isTransfer: true);
    final Transaction sameDayAfter = add(20, -7);
    final List<Transaction> rows = sortOldestFirst(<Transaction>[sameDayAfter, payment, old, sameDayBefore]);

    expect(statementWindowOf(rows, payment).map((int i) => rows[i]), <Transaction>[sameDayBefore, old]);
    expect(indexOfBalanceInWindow(rows, payment, (int i) => rows[i] == old), rows.indexOf(old));
    expect(indexOfBalanceInWindow(rows, payment, (int i) => rows[i] == sameDayAfter), -1);
    // Rows before [first] are not looked at
    expect(indexOfBalanceInWindow(rows, payment, (int i) => rows[i] == old, first: 1), -1);
  });

  test('the statement window stops at the rows older than the lookback before the payment', () {
    final Transaction tooOld = createTestTransaction(card, 'Shop', amount: -10, date: DateTime(2024, 1, 1));
    final Transaction recent = add(1, -5);
    final Transaction payment = add(10, 15, isTransfer: true);
    final List<Transaction> rows = <Transaction>[tooOld, recent, payment];

    expect(statementWindowOf(rows, payment).map((int i) => rows[i]), <Transaction>[recent]);
  });
}
