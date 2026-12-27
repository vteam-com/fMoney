import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/statement_gaps_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Account bank;

  setUp(() {
    resetTestData();
    // Test accounts start with every flag set, closed included.
    bank = createTestAccount('Bank')
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
  });

  /// Adds a transaction to [bank] on the 15th of each month of [year] listed in [months].
  List<Transaction> addMonthly(int year, Iterable<int> months) => <Transaction>[
    for (final int month in months)
      createAiTestTransaction(bank, payee: 'Grocer', amount: -10, date: DateTime(year, month, 15)),
  ];

  /// Returns the gaps of every account as of [today].
  List<StatementGap> gapsAsOf(DateTime today) => findStatementGaps(
    accounts: Data().accounts.iterableList(),
    transactions: Data().transactions.iterableList(),
    today: today,
  );

  test('months without transactions in an account active every month are missing statements', () {
    final List<Transaction> transactions = addMonthly(2024, <int>[1, 2, 3, 6, 7, 8, 9, 10, 11, 12]);

    final List<StatementGap> gaps = gapsAsOf(DateTime(2025, 1, 10));

    expect(gaps, hasLength(1));
    expect(gaps.single.kind, StatementGapKind.noTransactions);
    expect(gaps.single.from, DateTime(2024, 4));
    expect(gaps.single.to, DateTime(2024, 5, 31));
    expect(gaps.single.missingStatements, 2);
    // Shown in the account at the first transaction after the gap
    expect(gaps.single.transaction, transactions[3]);
  });

  test('an open account reminds of the full months since its last transaction, not of this month', () {
    addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9]);

    final List<StatementGap> gaps = gapsAsOf(DateTime(2024, 12, 10));

    expect(gaps.single.from, DateTime(2024, 10));
    expect(gaps.single.to, DateTime(2024, 11, 30));
  });

  test('an account closed at zero misses no statement, unlike one closed with money left', () {
    addMonthly(2024, <int>[1, 2, 3, 6, 7, 8, 9, 10, 11]);
    final Transaction last = createAiTestTransaction(bank, payee: 'Payout', amount: 90, date: DateTime(2024, 12, 15));
    bank.isOpen = false;
    Data().accounts.onAllDataLoaded();
    expect(bank.balance, 0);
    expect(gapsAsOf(DateTime(2025, 1, 10)), isEmpty);

    last.fieldAmount.value.setAmount(80);
    Data().accounts.onAllDataLoaded();
    expect(gapsAsOf(DateTime(2025, 1, 10)).single.from, DateTime(2024, 4));
  });

  test('an account quiet most months, or a closed one, has no rhythm to break', () {
    addMonthly(2024, <int>[1, 5, 11]);
    final Account closed = createTestAccount('Old')..isOpen = false;
    createAiTestTransaction(closed, payee: 'Grocer', amount: -10, date: DateTime(2020, 1, 15));

    expect(gapsAsOf(DateTime(2025, 1, 10)), isEmpty);
  });

  test('statements reconciled monthly that stop for months leave a reconcile gap, and an overdue one', () {
    final List<Transaction> transactions = addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    for (final Transaction t in transactions.where((Transaction t) => t.fieldDateTime.value!.month != 4)) {
      if (t.fieldDateTime.value!.month > 6 && t.fieldDateTime.value!.month < 10) {
        continue;
      }
      t.fieldStatus.value = TransactionStatus.reconciled;
      t.fieldReconciledDate.value = DateTime(2024, t.fieldDateTime.value!.month, 28);
    }

    final List<StatementGap> gaps = gapsAsOf(
      DateTime(2024, 12, 2),
    ).where((StatementGap gap) => gap.kind == StatementGapKind.notReconciled).toList();

    // April's statement is skipped, then July to September's.
    expect(gaps.map((StatementGap gap) => (gap.from, gap.to)), <(DateTime, DateTime)>[
      (DateTime(2024, 3, 28), DateTime(2024, 5, 28)),
      (DateTime(2024, 6, 28), DateTime(2024, 10, 28)),
    ]);
    expect(gaps.last.missingStatements, 3);
    // Shown in the account at the first transaction the skipped statement should have reconciled
    expect(gaps.first.transaction, transactions[3]);
  });

  test('reconciling everything left in one session closes the reconcile gaps', () {
    final List<Transaction> transactions = addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    for (final int i in <int>[0, 1, 2, 8]) {
      transactions[i].fieldStatus.value = TransactionStatus.reconciled;
      transactions[i].fieldReconciledDate.value = DateTime(2024, i + 1, 28);
    }
    final DateTime today = DateTime(2024, 12, 2);
    // April to August between two statements, then October and November since the last one
    expect(findStatementGapsOf(Data(), today: today), hasLength(2));

    final ReconcileService session = ReconcileService(
      account: bank,
      data: Data(),
      statementDate: today,
      statementBalance: bank.fieldOpeningBalance.value.asDouble() - 110,
    )..clearAll();
    expect(session.finish(), 7);

    expect(findStatementGapsOf(Data(), today: today), isEmpty);
  });

  test('an account reconciled long ago is overdue after its own reconcile warning months', () {
    final List<Transaction> transactions = addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    for (final Transaction t in transactions.take(3)) {
      t.fieldStatus.value = TransactionStatus.reconciled;
      t.fieldReconciledDate.value = DateTime(2024, t.fieldDateTime.value!.month, 28);
    }
    bank.fieldReconcileWarning.value = 12;

    expect(
      gapsAsOf(DateTime(2024, 12, 2)).where((StatementGap g) => g.kind == StatementGapKind.notReconciled),
      isEmpty,
    );

    bank.fieldReconcileWarning.value = 0;
    final StatementGap overdue = gapsAsOf(
      DateTime(2024, 12, 2),
    ).singleWhere((StatementGap g) => g.kind == StatementGapKind.notReconciled);
    expect(overdue.from, DateTime(2024, 3, 28));
    expect(overdue.to, DateTime(2024, 12, 2));
  });

  group('a credit card', () {
    late List<Transaction> charges;

    setUp(() {
      bank.fieldType.value = AccountType.credit;
      // Reconciled only for the first three months: a bank account would be overdue
      charges = addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
      for (final Transaction t in charges.take(3)) {
        t.fieldStatus.value = TransactionStatus.reconciled;
        t.fieldReconciledDate.value = DateTime(2024, t.fieldDateTime.value!.month, 28);
      }
    });

    test('that balances has no gap, as it balances by its payments rather than by reconciling', () {
      expect(gapsAsOf(DateTime(2024, 12, 2)), isEmpty);
    });

    test('is not paid off from its first unbalanced transaction to its last one', () {
      bank.firstUnbalancedTransactionId = charges[6].uniqueId;

      final StatementGap gap = gapsAsOf(DateTime(2024, 12, 2)).single;

      expect(gap.kind, StatementGapKind.notPaidOff);
      expect(gap.transaction, charges[6]);
      expect((gap.from, gap.to), (DateTime(2024, 7, 15), DateTime(2024, 11, 15)));
      expect(gap.missingStatements, 5);
    });

    test('a credit line too is not paid off, rather than not reconciled', () {
      bank.fieldType.value = AccountType.creditLine;
      bank.firstUnbalancedTransactionId = charges[6].uniqueId;

      expect(gapsAsOf(DateTime(2024, 12, 2)).single.kind, StatementGapKind.notPaidOff);
    });
  });

  test('the gaps of the data leave out voided transactions, which no statement holds', () {
    final List<Transaction> transactions = addMonthly(2024, <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
    transactions[4].fieldStatus.value = TransactionStatus.voided;

    expect(gapsAsOf(DateTime(2025, 1, 10)), isEmpty);
    final StatementGap gap = findStatementGapsOf(Data(), today: DateTime(2025, 1, 10)).single;
    expect((gap.kind, gap.from), (StatementGapKind.noTransactions, DateTime(2024, 5)));
    expect(findStatementGapsOf(Data(), today: DateTime(2025, 1, 10), accounts: <Account>[]), isEmpty);
  });
}
