import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/helpers/field_change_model.dart';
import 'package:money/shared/presentation/helpers/mutation_groups_helper.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account checking;
  late Account savings;

  setUp(() {
    resetTestData();
    checking = createTestAccount();
    savings = createTestAccount('Savings');
  });

  /// Returns the changes [describeFieldChanges] finds for [transaction], as "label: before > after".
  List<String> describe(Transaction transaction) => <String>[
    for (final FieldChange change in describeFieldChanges(transaction, Data().transactions))
      '${change.label}: ${change.before} > ${change.after}',
  ];

  /// Creates a transaction on checking and marks everything saved, so its next edit is a pending change.
  Transaction savedTransaction({double amount = -10}) {
    final Transaction transaction = createTestTransaction(checking, 'Grocer', amount: amount);
    MoneyDataIO().capturePendingChanges(Data()).markSaved();
    return transaction;
  }

  test('an added transaction lists the values it gets, not the defaults or its id', () {
    final Transaction added = createTestTransaction(checking, 'Grocer', amount: -12.5, date: DateTime(2026, 12, 18));

    expect(describe(added), <String>[
      'Date:  > 2026-12-18',
      'Account:  > Checking',
      'Payee/Transfer:  > Grocer',
      'Amount:  > -\$12.50',
    ]);
  });

  test('a changed transaction lists each changed field, before and after, as people read them', () {
    final Transaction counterpart = createTestTransaction(savings, null);
    final Transaction transaction = savedTransaction();

    transaction.recordEdit(() {
      transaction.fieldMemo.value = 'weekly';
      transaction.fieldTransfer.value = counterpart.uniqueId;
      transaction.fieldTransferSplit.value = 7;
    });

    expect(describe(transaction), <String>['Memo:  > weekly', 'Transfer:  > Savings', 'Transfer Split:  > 7']);
  });

  test('a change that reads the same both ways shows the stored values', () {
    final Transaction transaction = savedTransaction();

    // the same day, another time: the dates read alike
    transaction.recordEdit(() => transaction.fieldDateTime.value = DateTime(2024, 5, 1, 9));

    expect(describe(transaction), <String>['Date: 2024-05-01 00:00:00 > 2024-05-01 09:00:00']);
  });

  test('a transaction marked changed without an edit recorded lists nothing', () {
    final Transaction transaction = savedTransaction();
    transaction.mutation = MutationType.changed;

    expect(describe(transaction), isEmpty);
  });

  test('a deleted transaction lists the values it has in the file, even after an edit', () {
    final Transaction transaction = savedTransaction(amount: -900);
    transaction.recordEdit(() => transaction.fieldAmount.value.setAmount(-1));

    Data().transactions.deleteItem(transaction);

    expect(describe(transaction), contains('Amount: -\$900.00 > '));
    expect(describe(transaction), isNot(contains('Amount: -\$1.00 > ')));
  });

  test('a transfer to a transaction that is gone, and no transfer at all, read as nothing', () {
    final Transaction transaction = createTestTransaction(checking, null);
    expect(readableFieldText(transaction, transaction.fieldTransfer), isEmpty);
    expect(readableFieldText(transaction, transaction.fieldTransferSplit), isEmpty);

    transaction.fieldTransfer.value = 12345;
    expect(readableFieldText(transaction, transaction.fieldTransfer), isEmpty);
    expect(transaction.fieldTransfer.hasValueForReading, isTrue);
    expect(transaction.fieldMemo.hasValueForReading, isFalse);
  });

  test('a field without a value reads as nothing', () {
    final Transaction transaction = createTestTransaction(checking, null);
    transaction.fieldDateTime.value = null;

    expect(readableFieldText(transaction, transaction.fieldDateTime), isEmpty);
  });

  test('a transaction reads as its date, account, payee and amount', () {
    final Transaction transaction = createTestTransaction(checking, 'Grocer', amount: -12.5);

    expect(transaction.getRepresentation(), transaction.toString());
    expect(transaction.getRepresentation(), allOf(contains('2024-05-01'), contains('Checking'), contains('Grocer')));
  });

  test('a transaction reads with its amount in the currency of its account, as its amount field does', () {
    for (final (String currency, String amount) in <(String, String)>[
      ('USD', r'-$2,120.29'),
      ('CAD', r'-$2,120.29'),
      ('EUR', '-€2.120,29'),
    ]) {
      final Account account = createTestAccount('Account $currency')..fieldCurrency.value = currency;
      final Transaction transaction = createTestTransaction(account, 'Grocer', amount: -2120.29);

      expect(transaction.getRepresentation(), endsWith(' | $amount'));
      expect(readableFieldText(transaction, transaction.fieldAmount), amount);
    }
  });
}
